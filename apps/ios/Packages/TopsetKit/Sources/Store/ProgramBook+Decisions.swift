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
        let drafter = Authorship(name: author, reason: record.reason, proposalID: proposal.id)
        switch record.payload {
        case .newProgram(let spec):
            let startOn = spec.startOn.flatMap { Self.date(from: $0) } ?? ProgramCalendar.nextMonday(after: date)
            let program = start(spec, startOn: startOn, by: drafter, at: date)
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
}
