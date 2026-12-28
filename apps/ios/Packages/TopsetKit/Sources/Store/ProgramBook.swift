import Contracts
import Foundation
import SwiftData
import Training
import os

/// Why a proposal could not be accepted on this phone.
public enum ProgramBookError: Error, Equatable, Sendable {
    /// Already decided, withdrawn or past its date.
    case notPending
    /// A change to a program this phone has no active program for.
    case noProgram
    /// The change names days or exercises the current version doesn't have.
    case doesNotApply(PlanEditError)
}

/// Every change to programs: building, editing, accepting or rejecting an AI's
/// draft, "This week only", and undo. Each method writes to the phone's
/// database on the main actor and returns at once; the screen updates from
/// that write, and the program is queued to reach the server. A change to the
/// plan always writes a new version and a change-log entry, so it can be undone.
@MainActor
public struct ProgramBook {
    static let log = Logger(subsystem: "app.topset.Topset", category: "program-book")
    let context: ModelContext
    /// What days opened together read alike; nil when each opening reads for itself.
    var firstReads: FirstLoadReads?
    /// Reads a week as the plan has it, without the changes made for that week only.
    var leavesOutChanges = false
    /// Where this phone keeps the build-up to a max day.
    let defaults: UserDefaults

    public init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
    }

    // MARK: Reads

    public func activeProgram() -> Program? {
        let active = Program.Status.active.rawValue
        var descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == active },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    func findProgram(_ id: String) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    func findProposal(_ id: String) -> Proposal? {
        var descriptor = FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The plan before and after a draft, for its review screen. `before` is
    /// nil for a new program; `after` is nil when a change no longer applies.
    public func preview(_ proposal: Proposal) -> (before: ProgramSpec?, after: ProgramSpec?) {
        Self.preview(proposal, running: activeProgram()?.current?.plan)
    }

    /// The same, for a screen that already has the plan now running, so drawing it reads nothing.
    public static func preview(
        _ proposal: Proposal, running: ProgramSpec?
    ) -> (before: ProgramSpec?, after: ProgramSpec?) {
        guard let record = proposal.record else { return (nil, nil) }
        switch record.payload {
        case .newProgram(let spec):
            var keyed = spec
            keyed.days = PlanKeys.assigningKeys(spec.days)
            return (nil, keyed)
        case .programChange(let change):
            return (
                running, running.flatMap { version in Diagnostics.attempt { try version.applying(change.changes) } }
            )
        case .sessionAdjustment:
            return (nil, nil)
        }
    }

    // MARK: Writes

    /// Starts a program and makes it the active one from its first day. A
    /// program running now keeps going until then; the one replaced moves to
    /// All programs, and nothing is deleted.
    @discardableResult
    public func start(_ plan: ProgramSpec, startOn: Date, at date: Date = .now) -> Program {
        start(plan, startOn: startOn, by: .you, at: date)
    }

    @discardableResult
    func start(_ plan: ProgramSpec, startOn: Date, by author: Authorship, at date: Date) -> Program {
        let spec = plan
        var plan = fillingMaxes(plan, at: date)
        plan.days = PlanKeys.assigningKeys(plan.days)
        (plan.phaseName, plan.laterPhases) = (nil, [])
        plan.startOn = LocalDate.string(for: startOn)
        let previous = activeProgram()
        let waits = makeWay(forStartOn: startOn, at: date)
        let program = Program(
            id: author.programID ?? ProgramID().rawValue, name: plan.name, goal: Goal(rawValue: plan.goal) ?? .general,
            origin: author.name,
            startedOn: plan.startOn ?? LocalDate.string(for: startOn), at: date)
        if waits { program.status = .waiting }
        context.insert(program)
        let version = ProgramVersion(
            number: 1, plan: plan, authorName: author.name, summary: "Built \(plan.name)", reason: author.reason,
            editedByUser: author.editedByUser, proposalID: author.proposalID, at: date)
        version.program = program
        context.insert(version)
        let accepted = author.name == Actor.you.name ? "" : author.decision(accepted: true)
        let entry = ChangeEntry(
            action: .programCreated, actorName: author.name, title: "\(author.name): version 1",
            detail: "Built \(plan.name)\(accepted)", programID: program.id, proposalID: author.proposalID,
            afterVersion: 1, at: date)
        entry.replacedProgramID = previous?.id
        context.insert(entry)
        upload(program, at: date)
        addPhases(spec, after: program, by: author, at: date)
        save()
        refitMaxDay(at: date)
        return program
    }

    /// Saves an edited plan as the program's next version, from a week on.
    /// Returns nil when nothing changed.
    @discardableResult
    public func save(
        _ plan: ProgramSpec,
        to program: Program,
        fromWeek: Int? = nil,
        at date: Date = .now
    ) -> ProgramVersion? {
        writeVersion(VersionDraft(plan: plan, fromWeek: fromWeek), to: program, by: .you, at: date)
    }

    // MARK: Internals

    @discardableResult
    func writeVersion(_ draft: VersionDraft, to program: Program, by author: Authorship, at date: Date)
        -> ProgramVersion?
    {
        guard let current = program.current else { return nil }
        var plan = fillingMaxes(draft.plan, at: date)
        plan.days = PlanKeys.assigningKeys(plan.days)
        (plan.phaseName, plan.laterPhases) = (nil, [])
        plan.startOn = program.startedOn
        let items = PlanDiff.items(from: current.plan, to: plan, exerciseName: Catalog.name)
        guard !items.isEmpty else { return nil }
        let line = draft.summary ?? PlanDiff.sentence(items)
        let number = current.number + 1
        let week = draft.fromWeek ?? program.calendar?.currentWeek(now: date) ?? 1
        let version = ProgramVersion(
            number: number, plan: plan, authorName: author.name, summary: line, reason: author.reason,
            effectiveFromWeek: week, editedByUser: author.editedByUser, proposalID: author.proposalID, at: date)
        version.program = program
        context.insert(version)
        program.name = plan.name
        program.goal = Goal(rawValue: plan.goal) ?? program.goal
        program.updatedAt = date
        context.insert(
            ChangeEntry(
                action: .versionCreated, actorName: author.name, title: "\(author.name): version \(number)",
                detail: line + author.decision(accepted: author.accepted), programID: program.id,
                proposalID: author.proposalID, beforeVersion: current.number, afterVersion: number, at: date))
        upload(program, at: date)
        nameAlike(program, at: date)
        relinkPhases(after: program, at: date)
        save()
        return version
    }

    /// Queues the program to reach the server, in the same save as the change.
    func upload(_ program: Program, at date: Date) {
        Outbox.enqueue(.putProgram, recordID: program.id, in: context, at: date)
    }

    /// "2026-12-14" → that day at midnight here.
    public static func date(from localDate: String, calendar: Calendar = .current) -> Date? {
        let parts = localDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    func save() {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "program-book.save")
        }
    }
}
