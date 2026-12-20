import APIClient
import Contracts
import Foundation

/// Ran with a friend: naming friends on a run, answering a friend's ask, and
/// removing a link. Each waits on the server, because it reaches a friend.
extension SyncService {
    /// Friends whose own run started within 30 minutes of this one, to list
    /// first; empty when offline.
    public func runNearby(_ sessionID: String) async -> [String] {
        var found: [String] = []
        _ = await stepRequest(area: "runs.nearby") { api in found = try await api.runNearby(sessionID) }
        return found
    }

    /// Asks friends whether they ran this run with the lifter.
    public func askRanWith(_ sessionID: String, friendIDs: [String]) async -> StepAnswer {
        await stepRequest(area: "runs.ask") { api in
            let runs = try await api.askRanWith(sessionID, friendIDs: friendIDs)
            await self.engine.keep(runs)
        }
    }

    /// Says yes or no to a friend's ask. Yes links the lifter's own run or adds
    /// one, which the next pass brings into the log.
    public func answerRanWith(_ id: String, yes: Bool) async -> StepAnswer {
        let answer = await stepRequest(area: "runs.answer") { api in
            let runs = try await api.answerRanWith(id, yes: yes)
            await self.engine.keep(runs)
        }
        if answer == .done, yes { schedule() }
        return answer
    }

    /// Removes a link from both runs.
    public func removeRanWith(_ id: String) async -> StepAnswer {
        await stepRequest(area: "runs.remove") { api in
            try await api.removeRanWith(id)
            await self.engine.dropRanWith(id)
        }
    }
}
