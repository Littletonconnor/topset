import APIClient
import Contracts
import Foundation

/// Running clubs: each step waits on the server, then reads every club again
/// so the phone's copy shows the change at once.
extension SyncEngine {
    /// Runs one club step, then reads the clubs into the phone.
    func clubStep(using api: TopsetAPI, _ step: @Sendable (TopsetAPI) async throws -> Void) async throws {
        try await step(api)
        friendsState().apply(try await api.clubs())
        save()
    }
}
