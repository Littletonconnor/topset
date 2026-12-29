import APIClient
import Contracts
import Foundation
import SwiftData

/// Asking friends of friends: the asks and answers go up, and what comes down keeps showing the ones
/// still waiting to.
extension SyncEngine {
    func sendAsk(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        let id = entry.recordID
        do {
            switch entry.kind {
            case .askFriend: try await api.askFriend(id)
            case .acceptFriendAsk:
                try await api.acceptFriendAsk(id)
                // The new friend's page and the leaderboard come down on this pass, not in a few minutes.
                pulledFriendDetailsAt = nil
            case .declineFriendAsk: try await api.declineFriendAsk(id)
            default: return
            }
        } catch APIError.rejected(status: 404, _) {
            // Gone since the phone last read: they turned it off, left, or took it back. Trying again changes nothing.
            Diagnostics.note("Friend request gone", area: "friends")
        }
    }

    /// The asks this phone hasn't answered: an answer still waiting to go up counts.
    func unanswered(_ asks: [FriendAskRecord]?) -> [FriendAskRecord]? {
        guard let asks, !asks.isEmpty else { return asks }
        let answered = waitingIDs(.acceptFriendAsk).union(waitingIDs(.declineFriendAsk))
        return asks.filter { !answered.contains($0.athleteID) }
    }

    /// A friend's page with everyone asked on this phone shown as asked, sent or not.
    func withAsksWaiting(_ page: FriendPageRecord) -> FriendPageRecord {
        guard page.friends != nil else { return page }
        return page.asking(waitingIDs(.askFriend))
    }

    /// The records with a change of this kind still to go up.
    func waitingIDs(_ kind: OutboxEntry.Kind) -> Set<String> {
        let raw = kind.rawValue
        let entries = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.kindRaw == raw })
        let fresh = ModelContext(modelContainer)
        return Set((Diagnostics.attempt { try fresh.fetch(entries) } ?? []).map(\.recordID))
    }

    /// The photos in one friend's list of friends that the phone doesn't have, a few at a time.
    func pullPhotos(ofFriendsOf friendID: String, using api: TopsetAPI) async throws {
        let shown = Dictionary(
            (storedPage(friendID)?.page?.friends ?? []).compactMap { person in
                person.photo.map { (person.athleteID, $0) }
            }, uniquingKeysWith: { first, _ in first })
        guard !shown.isEmpty else { return }
        let kept = try modelContext.fetch(FetchDescriptor<FriendPhotoState>())
        let current = Dictionary(kept.map { ($0.id, $0.version) }, uniquingKeysWith: { first, _ in first })
        let missing = shown.filter { $0.key != friendID && current[$0.key] != $0.value }.keys.sorted()
        for start in stride(from: 0, to: missing.count, by: Self.photosAtOnce) {
            let batch = missing[start..<min(start + Self.photosAtOnce, missing.count)]
            try await withThrowingTaskGroup { group in
                for id in batch {
                    group.addTask {
                        if let photo = try await self.photo(of: id, using: api) { await self.keep(photo, of: id) }
                    }
                }
                try await group.waitForAll()
            }
            save()
        }
    }

    private static let photosAtOnce = 6

    /// Everyone whose photo a stored friend's list shows, so tidying up friends' photos leaves theirs.
    func shownInLists() -> Set<String> {
        let pages = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<FriendPageState>()) } ?? []
        return Set(pages.flatMap { $0.page?.friends ?? [] }.filter { $0.photo != nil }.map(\.athleteID))
    }
}
