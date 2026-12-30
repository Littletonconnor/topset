import Contracts
import Foundation
import SwiftData

/// Undoing changes.
extension ProgramBook {
    /// Undoes a change. Undo never rewinds history: a plan change writes a new
    /// version with the older content, so version numbers only go up. The undo
    /// reaches the server under its own id, pointing at the change it undid.
    public func undo(_ entry: ChangeEntry, at date: Date = .now) {
        guard entry.isUndoable, perform(undoOf: entry, at: date) else { return }
        entry.revertedAt = date
        let undo = ChangeEntry(
            action: .undone, actorName: Actor.you.name, title: "You: undo", detail: "Undid “\(entry.detail)”",
            programID: entry.programID, proposalID: entry.proposalID, at: date)
        undo.revertOf = entry.id
        context.insert(undo)
        if entry.action == .proposalRejected, entry.sentAt != nil {
            // Only the server can reopen a draft it has closed.
            Outbox.enqueue(.undoChange, recordID: entry.id, in: context, at: date)
        }
        if let program = entry.programID.flatMap(findProgram) {
            upload(program, at: date)
        }
        takeBackFromRunningWorkout(entry)
        save()
    }

    /// Undone in the middle of the workout it changed, the sets left go back too. Last, so it is saved with the undo.
    private func takeBackFromRunningWorkout(_ entry: ChangeEntry) {
        guard entry.action == .adjustmentAccepted || entry.action == .overrideAdded,
            let override = entry.overrideID.flatMap(findOverride), let program = override.program
        else { return }
        takeBackFromRunningWorkout(
            override.changes, program: program, week: override.week, dayKey: override.dayKey)
    }

    /// Makes an older version's plan the current one again, as a new version,
    /// so nothing is lost: "Back to version 2". Nil when it is already current.
    @discardableResult
    public func restore(_ version: ProgramVersion, of program: Program, at date: Date = .now) -> ProgramVersion? {
        let draft = VersionDraft(plan: version.plan, fromWeek: nil, summary: "Back to version \(version.number)")
        return writeVersion(draft, to: program, by: .you, at: date)
    }

    /// The change log line that created a version, for undoing it.
    public func entry(creating version: ProgramVersion, of program: Program) -> ChangeEntry? {
        let programID: String? = program.id
        let number: Int? = version.number
        let descriptor = FetchDescriptor<ChangeEntry>(
            predicate: #Predicate { $0.programID == programID && $0.afterVersion == number },
            sortBy: [SortDescriptor(\.at, order: .reverse)])
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first {
            $0.action == .versionCreated || $0.action == .programCreated
        }
    }

    /// What undoing each kind of change does on the phone. False when there is nothing left to undo.
    private func perform(undoOf entry: ChangeEntry, at date: Date) -> Bool {
        switch entry.action {
        case .versionCreated:
            guard let program = entry.programID.flatMap(findProgram),
                let older = program.versions.first(where: { $0.number == entry.beforeVersion })
            else { return false }
            let draft = VersionDraft(plan: older.plan, fromWeek: nil, summary: "Back to version \(older.number)")
            writeVersion(draft, to: program, by: .you, at: date)
        case .programCreated:
            guard let created = entry.programID.flatMap(findProgram) else { return false }
            // With several phases, the one running and those that wait go with the first.
            for phase in context.laterPhases(of: created) where phase.isInUse { markStopped(phase, at: date) }
            markStopped(created, at: date)
            if let replaced = entry.replacedProgramID.flatMap(findProgram), activeProgram() == nil {
                replaced.status = .active
                replaced.endedAt = nil
                replaced.updatedAt = date
                upload(replaced, at: date)
                waitLaterPhases(of: replaced, at: date)
            }
        case .proposalRejected:
            guard let proposal = entry.proposalID.flatMap(findProposal) else { return false }
            if Outbox.cancel(.rejectProposal, recordID: proposal.id, in: context) {
                // Never sent: the server still has it pending, so nothing reaches it.
                entry.sentAt = nil
            }
            proposal.status = .pending
            proposal.decidedAt = nil
        case .adjustmentAccepted, .overrideAdded:
            guard let override = entry.overrideID.flatMap(findOverride), override.isActive else { return false }
            override.deletedAt = date
            override.sentAt = nil
        case .programEnded, .undone:
            return false
        }
        return true
    }

    func findOverride(_ id: String) -> SessionOverride? {
        var descriptor = FetchDescriptor<SessionOverride>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }
}
