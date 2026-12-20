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

/// Ran with: each step waits on the server and keeps its answer, so the run's
/// page and the Friends tab show it at once.
extension SyncEngine {
    func keep(_ runs: RunsTogetherRecord) {
        friendsState().apply(runs)
        save()
    }

    func dropRanWith(_ id: String) {
        let state = friendsState()
        var runs = state.runsTogether
        runs.links.removeAll { $0.id == id }
        runs.asks.removeAll { $0.id == id }
        state.apply(runs)
        save()
    }
}
