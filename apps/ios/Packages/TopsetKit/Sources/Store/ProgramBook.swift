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
/// draft, and undo. Each method writes to the phone's database on the main
/// actor and returns at once; the screen updates from that write. A change
/// always writes a new version and a change-log entry, so it can be undone.
@MainActor
public struct ProgramBook {
    static let log = Logger(subsystem: "app.topset.Topset", category: "program-book")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    // MARK: Reads

    public func activeProgram() -> Program? {
        let active = Program.Status.active.rawValue
        var descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == active },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    func findProgram(_ id: String) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    func findProposal(_ id: String) -> Proposal? {
        var descriptor = FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// The plan before and after a draft, for its review screen. `before` is
    /// nil for a new program; `after` is nil when a change no longer applies.
    public func preview(_ proposal: Proposal) -> (before: ProgramSpec?, after: ProgramSpec?) {
        guard let record = proposal.record else { return (nil, nil) }
        switch record.payload {
        case .newProgram(let spec):
            var keyed = spec
            keyed.days = PlanKeys.assigningKeys(spec.days)
            return (nil, keyed)
        case .programChange(let change):
            let before = activeProgram()?.current?.plan
            return (before, try? before?.applying(change.changes))
        case .sessionAdjustment:
            return (nil, nil)
        }
    }

    // MARK: Writes

    /// Starts a program and makes it the active one. The program it replaces
    /// moves to Your programs; nothing is deleted.
    @discardableResult
    public func start(
        _ plan: ProgramSpec,
        startOn: Date,
        origin: String = Actor.you.name,
        reason: String? = nil,
        proposalID: String? = nil,
        editedByUser: Bool = false,
        at date: Date = .now
    ) -> Program {
        var plan = plan
        plan.days = PlanKeys.assigningKeys(plan.days)
        plan.startOn = LocalDate.string(for: startOn)
        let previous = activeProgram()
        if let previous {
            previous.status = .inactive
            previous.endedAt = date
            previous.updatedAt = date
        }
        let program = Program(
            name: plan.name, goal: Goal(rawValue: plan.goal) ?? .general, origin: origin,
            startedOn: plan.startOn ?? LocalDate.string(for: startOn), at: date)
        context.insert(program)
        let version = ProgramVersion(
            number: 1, plan: plan, authorName: origin, summary: "Built \(plan.name)", reason: reason,
            editedByUser: editedByUser, proposalID: proposalID, at: date)
        version.program = program
        context.insert(version)
        let accepted = origin == Actor.you.name ? "" : (editedByUser ? " · edited and accepted" : " · you accepted")
        let entry = ChangeEntry(
            action: .programCreated, actorName: origin, title: "\(origin): version 1",
            detail: "Built \(plan.name)\(accepted)", programID: program.id, proposalID: proposalID,
            afterVersion: 1, at: date)
        entry.replacedProgramID = previous?.id
        context.insert(entry)
        save()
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
        writeVersion(plan, to: program, fromWeek: fromWeek, author: Actor.you.name, at: date)
    }

    /// Accepts an AI's draft, as it is or as the lifter edited it. The draft
    /// becomes a version exactly as the server will write it when it hears the
    /// accept; the lifter's edits are then saved as their own next version.
    /// (Like every hand edit, that one stays on the phone until programs sync.)
    public func accept(_ proposal: Proposal, editedPlan: ProgramSpec? = nil, at date: Date = .now)
        throws(ProgramBookError)
    {
        guard proposal.isPending(now: date), let record = proposal.record else { throw .notPending }
        let author = record.author.name
        switch record.payload {
        case .newProgram(let spec):
            let startOn = spec.startOn.flatMap(Self.date(from:)) ?? ProgramCalendar.nextMonday(after: date)
            let program = start(
                spec, startOn: startOn, origin: author, reason: record.reason, proposalID: proposal.id, at: date)
            if let editedPlan {
                writeVersion(editedPlan, to: program, fromWeek: 1, author: Actor.you.name, editedByUser: true, at: date)
            }
        case .programChange(let change):
            guard let program = activeProgram(), let current = program.current else { throw .noProgram }
            let plan: ProgramSpec
            do throws(PlanEditError) {
                plan = try current.plan.applying(change.changes)
            } catch {
                throw .doesNotApply(error)
            }
            writeVersion(
                plan, to: program, fromWeek: change.effectiveFromWeek, author: author, reason: record.reason,
                proposalID: proposal.id, accepted: true, at: date)
            if let editedPlan {
                writeVersion(
                    editedPlan, to: program, fromWeek: change.effectiveFromWeek, author: Actor.you.name,
                    editedByUser: true, at: date)
            }
        case .sessionAdjustment:
            context.insert(
                ChangeEntry(
                    action: .adjustmentAccepted, actorName: author, title: "\(author): today's workout",
                    detail: "\(record.title) · you accepted", proposalID: proposal.id, at: date))
        }
        proposal.status = .accepted
        proposal.decidedAt = date
        Outbox.enqueue(.acceptProposal, recordID: proposal.id, in: context, at: date)
        save()
    }

    /// Rejects an AI's draft. Nothing in the plan changes.
    public func reject(_ proposal: Proposal, at date: Date = .now) {
        guard proposal.isPending(now: date) else { return }
        proposal.status = .rejected
        proposal.decidedAt = date
        context.insert(
            ChangeEntry(
                action: .proposalRejected, actorName: Actor.you.name,
                title: "You: rejected \(proposal.authorName)'s draft",
                detail: proposal.title, proposalID: proposal.id, at: date))
        Outbox.enqueue(.rejectProposal, recordID: proposal.id, in: context, at: date)
        save()
    }

    /// Ends the active program early. It stays under Your programs.
    public func end(_ program: Program, at date: Date = .now) {
        guard program.status == .active else { return }
        program.status = .ended
        program.endedAt = date
        program.updatedAt = date
        context.insert(
            ChangeEntry(
                action: .programEnded, actorName: Actor.you.name, title: "You: ended \(program.name)",
                detail: "Moved to Your programs", programID: program.id, at: date))
        save()
    }

    /// Undoes a change. Undo never rewinds history: it writes a new version
    /// with the older content, so version numbers only go up.
    public func undo(_ entry: ChangeEntry, at date: Date = .now) {
        guard entry.isUndoable else { return }
        switch entry.action {
        case .versionCreated:
            guard let program = entry.programID.flatMap(findProgram),
                let older = program.versions.first(where: { $0.number == entry.beforeVersion })
            else { return }
            writeVersion(
                older.plan, to: program, fromWeek: nil, author: Actor.you.name,
                summary: "Back to version \(older.number)", at: date)
        case .programCreated:
            guard let created = entry.programID.flatMap(findProgram) else { return }
            created.status = .inactive
            created.endedAt = date
            created.updatedAt = date
            if let replaced = entry.replacedProgramID.flatMap(findProgram), activeProgram() == nil {
                replaced.status = .active
                replaced.endedAt = nil
                replaced.updatedAt = date
            }
        case .proposalRejected:
            // Only while the rejection is still on the phone: once the server
            // has it, the next sync would close the draft again.
            guard let proposal = entry.proposalID.flatMap(findProposal),
                Outbox.cancel(.rejectProposal, recordID: proposal.id, in: context)
            else { return }
            proposal.status = .pending
            proposal.decidedAt = nil
        case .adjustmentAccepted, .programEnded, .undone:
            return
        }
        entry.revertedAt = date
        let undo = ChangeEntry(
            action: .undone, actorName: Actor.you.name, title: "You: undo", detail: "Undid “\(entry.detail)”",
            programID: entry.programID, proposalID: entry.proposalID, at: date)
        undo.revertOf = entry.id
        context.insert(undo)
        save()
    }

    // MARK: Internals

    @discardableResult
    private func writeVersion(
        _ plan: ProgramSpec,
        to program: Program,
        fromWeek: Int?,
        author: String,
        reason: String? = nil,
        proposalID: String? = nil,
        editedByUser: Bool = false,
        accepted: Bool = false,
        summary: String? = nil,
        at date: Date
    ) -> ProgramVersion? {
        guard let current = program.current else { return nil }
        var plan = plan
        plan.days = PlanKeys.assigningKeys(plan.days)
        plan.startOn = program.startedOn
        let items = PlanDiff.items(from: current.plan, to: plan, exerciseName: Catalog.name)
        guard !items.isEmpty else { return nil }
        let line = summary ?? PlanDiff.sentence(items)
        let number = current.number + 1
        let week = fromWeek ?? program.calendar?.currentWeek(now: date) ?? 1
        let version = ProgramVersion(
            number: number, plan: plan, authorName: author, summary: line, reason: reason,
            effectiveFromWeek: week, editedByUser: editedByUser, proposalID: proposalID, at: date)
        version.program = program
        context.insert(version)
        program.name = plan.name
        program.goal = Goal(rawValue: plan.goal) ?? program.goal
        program.updatedAt = date
        let decided = accepted ? (editedByUser ? " · edited and accepted" : " · you accepted") : ""
        context.insert(
            ChangeEntry(
                action: .versionCreated, actorName: author, title: "\(author): version \(number)",
                detail: line + decided, programID: program.id, proposalID: proposalID,
                beforeVersion: current.number, afterVersion: number, at: date))
        save()
        return version
    }

    /// "2026-12-14" → that day at midnight here.
    static func date(from localDate: String, calendar: Calendar = .current) -> Date? {
        let parts = localDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    func save() {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save: \(error.localizedDescription, privacy: .public)")
        }
    }
}
