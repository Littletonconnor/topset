import APIClient
import Contracts
import Foundation
import SwiftData

/// Sending programs, decisions, undos and custom exercises. Every one goes
/// under the ids the phone made, so a resend after a lost reply is harmless
/// and Undo on the phone names the same change the server holds.
extension SyncEngine {
    /// An accept or a reject, with the ids of what it wrote on the phone.
    func sendDecision(_ outbox: OutboxEntry, using api: TopsetAPI) async throws {
        guard let id = ProposalID(rawValue: outbox.recordID) else { return }
        let accepting = outbox.kind == .acceptProposal
        let entry = decisionEntry(for: outbox.recordID, accepted: accepting)
        let changeID = entry.flatMap { ChangeID(rawValue: $0.id) }
        if accepting {
            let version = entry.flatMap(acceptedVersion)
            let ids = DecisionIDs(
                changeID: changeID, versionID: version.flatMap { VersionID(rawValue: $0.id) },
                overrideID: entry?.overrideID.flatMap { SessionOverrideID(rawValue: $0) })
            try await api.acceptProposal(id, ids: ids)
            version?.sentAt = .now
        } else {
            try await api.rejectProposal(id, note: rejectionNote(outbox.recordID), changeID: changeID)
        }
        // The server holds it now: Undo of a rejection goes through the server from here on.
        entry?.sentAt = .now
    }

    /// The undo of a change only the server can reverse, under the undo's own id.
    func sendUndo(of changeID: String, using api: TopsetAPI) async throws {
        let action = ChangeEntry.Action.undone.rawValue
        var descriptor = FetchDescriptor<ChangeEntry>(
            predicate: #Predicate { $0.revertOf == changeID && $0.actionRaw == action },
            sortBy: [SortDescriptor(\.at, order: .reverse)])
        descriptor.fetchLimit = 1
        guard let undo = try modelContext.fetch(descriptor).first, let id = ChangeID(rawValue: changeID),
            let undoID = ChangeID(rawValue: undo.id)
        else { return }
        try await api.undoChange(id, undoID: undoID)
        undo.sentAt = .now
    }

    /// What the server has not heard about a program. Anything past one
    /// upload's limits is queued again for the next pass.
    func sendProgram(_ programID: String, using api: TopsetAPI) async throws {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == programID })
        descriptor.fetchLimit = 1
        guard let program = try modelContext.fetch(descriptor).first else { return }
        let log = try modelContext.fetch(
            FetchDescriptor<ChangeEntry>(predicate: #Predicate { $0.programID == programID }))
        guard let upload = program.upload(changes: log) else { return }
        try await api.putProgram(upload)
        program.markSent(upload, changes: log, at: .now)
        if program.hasUnsent(changes: log) {
            Outbox.enqueue(.putProgram, recordID: programID, in: modelContext)
            // Saved now, so the acknowledgement sees the newer revision and keeps the entry for the rest.
            save()
        }
    }

    func sendExercise(_ exerciseID: String, using api: TopsetAPI) async throws {
        var descriptor = FetchDescriptor<CustomExercise>(predicate: #Predicate { $0.id == exerciseID })
        descriptor.fetchLimit = 1
        guard let record = try modelContext.fetch(descriptor).first?.record else { return }
        try await api.putExercise(record)
    }

    /// The note you wrote when rejecting a draft, if any.
    private func rejectionNote(_ proposalID: String) -> String? {
        var descriptor = FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == proposalID })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try modelContext.fetch(descriptor) }?.first?.decisionNote
    }

    /// The change-log line a decision wrote: the AI's draft taking effect, or
    /// the rejection. The lifter's own edits to an accepted draft are separate
    /// lines that go with the program.
    private func decisionEntry(for proposalID: String, accepted: Bool) -> ChangeEntry? {
        let log =
            Diagnostics.attempt {
                try modelContext.fetch(
                    FetchDescriptor<ChangeEntry>(
                        predicate: #Predicate { $0.proposalID == proposalID },
                        sortBy: [SortDescriptor(\.at, order: .reverse)]))
            } ?? []
        let actions: Set<ChangeEntry.Action> =
            accepted ? [.programCreated, .versionCreated, .adjustmentAccepted] : [.proposalRejected]
        return log.first { actions.contains($0.action) && $0.revertedAt == nil }
            ?? log.first { actions.contains($0.action) }
    }

    private func acceptedVersion(_ entry: ChangeEntry) -> ProgramVersion? {
        guard let programID = entry.programID, let number = entry.afterVersion else { return nil }
        let descriptor = FetchDescriptor<ProgramVersion>(
            predicate: #Predicate { $0.program?.id == programID && $0.number == number })
        return Diagnostics.attempt { try modelContext.fetch(descriptor) }?.first
    }
}
