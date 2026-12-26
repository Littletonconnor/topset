import APIClient
import Contracts
import Foundation

/// Opening a friend's program needs the server there and then; starting it goes through `ProgramBook` and
/// the outbox.
extension SyncService {
    /// What opening a program link found.
    public enum SharedProgramLookup: Equatable, Sendable {
        case found(SharedProgramRecord)
        /// No such link, or the friend stopped sharing it.
        case dead
        /// Training with a friend needs a Topset account.
        case needsAccount
        case offline
    }

    /// The program behind a friend's link.
    public func sharedProgram(code: String) async -> SharedProgramLookup {
        if let staged = ScreenTour.sharedProgram { return staged }
        return switch await friendsRequest(area: "friends.program", { try await $0.sharedProgram(code: code) }) {
        case .done(let program): .found(program)
        case .gone: .dead
        case .needsAccount: .needsAccount
        case .offline, .failed: .offline
        }
    }
}
