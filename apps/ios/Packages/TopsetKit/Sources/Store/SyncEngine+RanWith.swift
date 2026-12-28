import Contracts
import Foundation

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
