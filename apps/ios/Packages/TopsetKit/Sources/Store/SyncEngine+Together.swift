import APIClient
import Contracts
import Foundation
import SwiftData

/// The same program with friends going up: a link to one, starting from a friend's, and stopping. Each goes
/// after the program itself.
extension SyncEngine {
    func sendTogether(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        let parts = entry.recordID.split(separator: ":").map(String.init)
        guard let first = parts.first, let programID = ProgramID(rawValue: first) else { return }
        do {
            switch (entry.kind, parts.count) {
            case (.putProgramLink, 2): try await api.putProgramLink(programID, code: parts[1])
            case (.joinProgram, 2): try await api.joinSharedProgram(code: parts[1], programID: programID)
            case (.leaveProgram, _): try await api.leaveProgramFriends(programID)
            default: return
            }
        } catch APIError.rejected(let status, _) where entry.kind == .joinProgram && [404, 409].contains(status) {
            // The friend stopped sharing it, or four people run it by now. The lifter has their own copy
            // either way, so there is nothing to send again.
            Diagnostics.note("program join refused", area: "friends", ["status": .int(status)])
        }
    }
}
