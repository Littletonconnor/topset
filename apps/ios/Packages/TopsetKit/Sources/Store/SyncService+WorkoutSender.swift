import APIClient
import Contracts

/// Asking whoever sent a workout link to be friends. Both need the server, so the sheet waits for them.
extension SyncService {
    /// What opening a workout link found.
    public enum SenderLookup: Equatable, Sendable {
        case found(WorkoutSenderRecord)
        /// No such link, or its workout was deleted.
        case dead
        /// Being friends needs a Topset account.
        case needsAccount
        case offline
    }

    /// Who sent a workout, for "Ask Sam to be friends?".
    public func workoutSender(code: String) async -> SenderLookup {
        if let staged = ScreenTour.workoutSender { return staged }
        return switch await friendsRequest(area: "friends.sender", { try await $0.workoutSender(code: code) }) {
        case .done(let sender): .found(sender)
        case .gone: .dead
        case .needsAccount: .needsAccount
        case .offline, .failed: .offline
        }
    }

    /// Asks a workout's sender to be friends.
    ///
    /// - Returns: Whether they were asked; false when the server couldn't be reached or said no.
    public func askWorkoutSender(code: String) async -> Bool {
        let outcome = await friendsRequest(area: "friends.ask-sender") { try await $0.askWorkoutSender(code: code) }
        guard case .done = outcome else { return false }
        Diagnostics.note("workout sender asked", area: "friends")
        return true
    }
}
