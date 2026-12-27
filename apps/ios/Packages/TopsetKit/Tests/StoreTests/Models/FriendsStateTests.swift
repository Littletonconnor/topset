import Foundation
import SwiftData
import Testing

@testable import Contracts
@testable import Store

@MainActor
@Suite("What the phone keeps of friends")
struct FriendsStateTests {
    private func leaderboard(_ entries: [(String, Double)]) -> FriendLeaderboardRecord {
        FriendLeaderboardRecord(
            from: "2026-09-28",
            people: ["me", "jo"].map {
                .init(athleteID: $0, displayName: $0, me: $0 == "me", trophies: [], weeks: nil, newBests: nil)
            },
            records: [
                .init(
                    kind: .pullUps, exerciseID: nil, entries: entries.map { .init(athleteID: $0.0, value: $0.1) },
                    private: [])
            ], bests: [])
    }

    @Test("notes a record taken once, forgets it when a friend takes it back, and only changes with news")
    func taken() {
        let state = FriendsState(at: .now)
        state.apply(leaderboard([("me", 12), ("jo", 10)]))
        // The first copy has nothing to compare with.
        #expect(state.takenRecords.isEmpty)
        state.apply(leaderboard([("jo", 14), ("me", 12)]))
        #expect(state.takenRecords.isEmpty)
        state.apply(leaderboard([("me", 15), ("jo", 14)]))
        #expect(state.takenRecords == ["pull_ups"])
        let version = state.version
        state.apply(leaderboard([("me", 15), ("jo", 14)]))
        #expect(state.version == version)
        state.apply(leaderboard([("jo", 16), ("me", 15)]))
        #expect(state.takenRecords.isEmpty)
    }

    @Test("a record seen is never shown again")
    func seen() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let state = FriendsState(at: .now)
        container.mainContext.insert(state)
        state.apply(leaderboard([("jo", 14), ("me", 12)]))
        state.apply(leaderboard([("me", 15), ("jo", 14)]))
        FriendsBook(context: container.mainContext).sawRecord("pull_ups")
        #expect(state.takenRecords.isEmpty)
    }
}
