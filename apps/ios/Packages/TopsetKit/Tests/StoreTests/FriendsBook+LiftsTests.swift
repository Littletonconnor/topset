import Foundation
import SwiftData
import Testing

@testable import Contracts
@testable import Store

@MainActor
@Suite("Friends' lifts")
struct FriendsBookLiftsTests {
    let container: ModelContainer
    let book: FriendsBook
    let now = Date(timeIntervalSince1970: 1_797_100_000)
    private let squat = "back-squat"

    /// The reader, Alex who squats, and Ben who doesn't.
    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
        let state = FriendsState(at: now)
        container.mainContext.insert(state)
        state.apply(tab(alexLifts: [squat]), at: now)
        container.mainContext.insert(FriendLiftsState(lifts, at: now))
        try container.mainContext.save()
    }

    private func tab(alexLifts: [String]) -> FriendsTabRecord {
        FriendsTabRecord(
            people: [
                FriendRecord(
                    athleteID: "ath_me", displayName: "Sam", me: true, friendsSince: nil, week: nil, lifts: [squat]),
                FriendRecord(
                    athleteID: "ath_alex", displayName: "Alex", me: false, friendsSince: nil, week: nil,
                    lifts: alexLifts),
                FriendRecord(athleteID: "ath_ben", displayName: "Ben", me: false, friendsSince: nil, week: nil),
            ], latest: [], strength: [])
    }

    private var lifts: FriendLiftsRecord {
        FriendLiftsRecord(
            exerciseID: squat,
            friends: [
                FriendLiftHistoryRecord(
                    athleteID: "ath_alex", displayName: "Alex", weights: false, level: nil, gainPct: 4, times: 3,
                    days: [FriendLiftDayRecord(localDate: "2026-12-18", gainPct: 0, e1rmLb: nil, topSet: nil)])
            ])
    }

    private func shown() throws -> [String] {
        let stored = try container.mainContext.fetch(FetchDescriptor<FriendLiftsState>()).first
        return try #require(stored?.lifts).friends.map(\.athleteID)
    }

    @Test("removing a friend takes their lifts off the phone")
    func removes() throws {
        #expect(try shown() == ["ath_alex"])
        book.remove("ath_alex", at: now)
        #expect(try shown().isEmpty)
    }

    @Test("a friend who stops showing the lift is dropped on the next pass")
    func stopsShowing() async throws {
        await SyncEngine(modelContainer: container).pruneFriendLifts(to: tab(alexLifts: []), now: now)
        let stored = try ModelContext(container).fetch(FetchDescriptor<FriendLiftsState>()).first
        #expect(stored?.lifts?.friends.isEmpty == true)
    }
}
