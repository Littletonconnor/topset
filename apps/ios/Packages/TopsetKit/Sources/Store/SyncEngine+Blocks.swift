import Contracts

/// Who is blocked, as this phone last left it.
extension SyncEngine {
    /// The server's list, with what is still waiting to go up: someone just unblocked stays off it, and
    /// someone just blocked stays on.
    func blocked(_ latest: [BlockedLifterRecord]?, kept: [BlockedLifterRecord]?) -> [BlockedLifterRecord]? {
        guard let latest else { return nil }
        let unblocked = waitingIDs(.unblockFriend)
        let known = Set(latest.map(\.athleteID))
        let waiting = waitingToBlock().subtracting(known)
        return ((kept ?? []).filter { waiting.contains($0.athleteID) } + latest)
            .filter { !unblocked.contains($0.athleteID) }
    }

    /// Everyone blocked or reported on this phone whom the server hasn't heard about yet.
    func waitingToBlock() -> Set<String> {
        waitingIDs(.blockFriend)
            .union(waitingIDs(.reportFriend).compactMap { $0.split(separator: ":").first.map(String.init) })
    }
}
