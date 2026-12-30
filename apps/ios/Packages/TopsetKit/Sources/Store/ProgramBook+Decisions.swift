import Contracts
import Foundation
import SwiftData

/// Deciding an AI's drafts: accept, as drafted or edited, and reject.
extension ProgramBook {
    /// Accepts an AI's draft, as it is or as the lifter edited it. The draft
    /// becomes a version exactly as the server will write it when it hears the
    /// accept; the lifter's edits are then saved as their own next version.
    /// (Like every hand edit, that one stays on the phone until programs sync.)
    public func accept(_ proposal: Proposal, editedPlan: ProgramSpec? = nil, at date: Date = .now)
        throws(ProgramBookError)
    {
        guard proposal.isPending(now: date), let record = proposal.record else { throw .notPending }
        let author = record.author.name
        // Read by the running workout last, so it is saved together with the answer.
        var running: (() -> Void)?
        let drafter = Authorship(name: author, reason: record.reason, proposalID: proposal.id)
        switch record.payload {
        case .newProgram(let spec):
            let startOn = spec.startOn.flatMap { Self.date(from: $0) } ?? ProgramCalendar.nextMonday(after: date)
            var starter = drafter
            starter.programID = record.programID.flatMap { ProgramID(rawValue: $0)?.rawValue }
            let program = start(spec, startOn: startOn, by: starter, at: date)
            if let editedPlan {
                writeVersion(VersionDraft(plan: editedPlan, fromWeek: 1), to: program, by: .youEditing, at: date)
            }
        case .programChange(let change):
            guard let program = activeProgram(), let current = program.current else { throw .noProgram }
            let plan: ProgramSpec
            do throws(PlanEditError) {
                plan = try current.plan.applying(change.changes)
            } catch {
                throw .doesNotApply(error)
            }
            var accepted = drafter
            accepted.accepted = true
            writeVersion(
                VersionDraft(plan: plan, fromWeek: change.effectiveFromWeek), to: program, by: accepted, at: date)
            if let editedPlan {
                let edited = VersionDraft(plan: editedPlan, fromWeek: change.effectiveFromWeek)
                writeVersion(edited, to: program, by: .youEditing, at: date)
            }
        case .sessionAdjustment(let adjustment):
            let entry = ChangeEntry(
                action: .adjustmentAccepted, actorName: author, title: "\(author): today's workout",
                detail: "\(record.title) · you accepted", proposalID: proposal.id, at: date)
            let program = record.programID.flatMap(findProgram)
            if let program, let override = override(for: adjustment, on: program, proposalID: proposal.id, at: date) {
                entry.programID = override.program?.id
                entry.overrideID = override.id
                running = {
                    self.applyToRunningWorkout(
                        adjustment.changes, program: program, week: override.week, dayKey: override.dayKey)
                }
            }
            context.insert(entry)
        }
        proposal.status = .accepted
        proposal.decidedAt = date
        Outbox.enqueue(.acceptProposal, recordID: proposal.id, in: context, at: date)
        running?()
        save()
    }

    /// The week's override an accepted session adjustment makes, as the server
    /// makes it: on the program it names, in the week of its date, on its day.
    /// Nil when it names no day or the date falls outside the program.
    private func override(
        for adjustment: SessionAdjustment, on program: Program, proposalID: String, at date: Date
    ) -> SessionOverride? {
        guard !adjustment.changes.isEmpty, let dayKey = adjustment.dayKey, let calendar = program.calendar,
            let day = Self.date(from: adjustment.date)
        else { return nil }
        let week = calendar.week(of: day)
        guard (1...calendar.weeks).contains(week) else { return nil }
        let override = SessionOverride(
            week: week, dayKey: dayKey, changes: adjustment.changes, proposalID: proposalID, at: date)
        override.program = program
        context.insert(override)
        return override
    }

    /// Rejects an AI's draft. Nothing in the plan changes. The note, when
    /// there is one, goes to the server for the AI to read.
    public func reject(_ proposal: Proposal, note: String? = nil, at date: Date = .now) {
        guard proposal.isPending(now: date) else { return }
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        proposal.setDecisionNote(trimmed?.isEmpty == false ? trimmed.map { String($0.prefix(280)) } : nil)
        proposal.status = .rejected
        proposal.decidedAt = date
        context.insert(
            ChangeEntry(
                action: .proposalRejected, actorName: Actor.you.name,
                title: "You: rejected \(proposal.authorName)'s draft",
                detail: proposal.decisionNote.map { "\(proposal.title) · “\($0)”" } ?? proposal.title,
                proposalID: proposal.id, at: date))
        Outbox.enqueue(.rejectProposal, recordID: proposal.id, in: context, at: date)
        save()
    }
}
