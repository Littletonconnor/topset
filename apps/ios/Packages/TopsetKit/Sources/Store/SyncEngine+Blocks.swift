import Contracts

/// Who is blocked, as this phone last left it.
extension SyncEngine {
    /// The server's list, with what is still waiting to go up: someone just unblocked stays off it, and
    /// someone just blocked stays on.
    func blocked(_ latest: [BlockedLifterRecord]?, kept: [BlockedLifterRecord]?) -> [BlockedLifterRecord]? {
        guard let latest else { return nil }
        let unblocked = waitingIDs(.unblockFriend)
        let reported = waitingIDs(.reportFriend).compactMap { $0.split(separator: ":").first.map(String.init) }
        let known = Set(latest.map(\.athleteID))
        let waiting = waitingIDs(.blockFriend).union(reported).subtracting(known)
        return ((kept ?? []).filter { waiting.contains($0.athleteID) } + latest)
            .filter { !unblocked.contains($0.athleteID) }
    }
}
