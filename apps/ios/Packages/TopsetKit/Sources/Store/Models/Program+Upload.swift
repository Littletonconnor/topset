import Contracts
import Foundation
import SwiftData
import Training

/// What the server has not heard about a program yet, as one upload.
extension Program {
    /// The program with its unsent versions, overrides and change-log lines,
    /// at most `ProgramUpload.limit` of each, oldest first; the rest go in the
    /// next upload. Nil when the program's id is not a valid one.
    func upload(changes log: [ChangeEntry]) -> ProgramUpload? {
        guard let id = ProgramID(rawValue: id) else { return nil }
        let byNumber = Dictionary(versions.map { ($0.number, $0) }) { first, _ in first }
        let versions = versions.filter { $0.sentAt == nil }.sorted { $0.number < $1.number }
            .prefix(ProgramUpload.limit)
            .compactMap { $0.record(parent: byNumber[$0.number - 1]) }
        let overrides = overrides.filter { $0.sentAt == nil }.sorted { $0.createdAt < $1.createdAt }
            .prefix(ProgramUpload.limit).compactMap(\.record)
        let changes = log.filter { $0.programID == self.id && $0.sentAt == nil }.sorted { $0.at < $1.at }
            .compactMap { $0.record(versions: byNumber, in: log) }.prefix(ProgramUpload.limit)
        return ProgramUpload(
            id: id, name: name, goal: goal.rawValue, status: status.upload, startedOn: startedOn,
            endedOn: status == .active ? nil : endedAt.map { LocalDate.string(for: $0) }, resumes: resumes,
            phase: phase, origin: origin == Actor.you.name ? .built : .ai, versions: versions,
            overrides: Array(overrides),
            changes: Array(changes))
    }

    /// True when something is left after an upload, so another is queued.
    func hasUnsent(changes log: [ChangeEntry]) -> Bool {
        versions.contains { $0.sentAt == nil } || overrides.contains { $0.sentAt == nil }
            || log.contains { $0.programID == id && $0.sentAt == nil && $0.uploadAction(in: log) != nil }
    }

    /// True when the server has stored every version, override and change-log
    /// line, so a server list without the program means it was deleted there.
    func isAllSent(changes log: [ChangeEntry]) -> Bool {
        !versions.isEmpty && !hasUnsent(changes: log)
    }

    /// Marks what an upload carried as stored on the server.
    func markSent(_ upload: ProgramUpload, changes log: [ChangeEntry], at date: Date) {
        let versionIDs = Set(upload.versions.map(\.id.rawValue))
        let overrideIDs = Set(upload.overrides.map(\.id.rawValue))
        let changeIDs = Set(upload.changes.map(\.id.rawValue))
        for version in versions where versionIDs.contains(version.id) {
            version.sentAt = date
        }
        for override in overrides where overrideIDs.contains(override.id) {
            override.sentAt = date
        }
        for entry in log where changeIDs.contains(entry.id) {
            entry.sentAt = date
        }
    }
}

extension Program.Status {
    var upload: ProgramUpload.Status {
        switch self {
        case .active: .active
        // The server has one program running at a time; this one is sent again as active on its first day.
        case .waiting, .inactive: .inactive
        case .ended: .ended
        }
    }
}

extension ProgramVersion {
    func record(parent: ProgramVersion?) -> ProgramVersionRecord? {
        guard let id = VersionID(rawValue: id) else { return nil }
        return ProgramVersionRecord(
            id: id, number: number, parentVersionID: parent.flatMap { VersionID(rawValue: $0.id) }, plan: plan,
            effectiveFromWeek: effectiveFromWeek, reason: reason,
            proposalID: proposalID.flatMap { ProposalID(rawValue: $0) }, editedByUser: editedByUser,
            createdAt: createdAt)
    }
}

extension ChangeEntry {
    /// The action an upload carries this line as. Nil for lines that reach the
    /// server another way: a decision on a draft goes with its accept or
    /// reject, and the undo of a rejection goes on its own.
    func uploadAction(in log: [ChangeEntry]) -> ProgramChangeRecord.Action? {
        switch action {
        case .programCreated: proposalID == nil ? .programCreated : nil
        case .versionCreated: proposalID == nil ? .versionCreated : nil
        case .programEnded: .programEnded
        case .overrideAdded: .overrideAdded
        case .undone:
            log.first { $0.id == revertOf }?.action == .proposalRejected ? nil : .changeReverted
        case .proposalRejected, .adjustmentAccepted: nil
        }
    }

    func record(versions: [Int: ProgramVersion], in log: [ChangeEntry]) -> ProgramChangeRecord? {
        guard let action = uploadAction(in: log), let id = ChangeID(rawValue: id) else { return nil }
        let version = { (number: Int?) in number.flatMap { versions[$0] }.flatMap { VersionID(rawValue: $0.id) } }
        return ProgramChangeRecord(
            id: id, at: at, action: action, summary: detail, beforeVersionID: version(beforeVersion),
            afterVersionID: version(afterVersion), overrideID: overrideID.flatMap { SessionOverrideID(rawValue: $0) },
            revertOf: revertOf.flatMap { ChangeID(rawValue: $0) })
    }
}
