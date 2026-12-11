import Contracts
import Foundation
import SwiftData

/// Ending a program and undoing changes.
extension ProgramBook {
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
            let draft = VersionDraft(plan: older.plan, fromWeek: nil, summary: "Back to version \(older.number)")
            writeVersion(draft, to: program, by: .you, at: date)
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
}
