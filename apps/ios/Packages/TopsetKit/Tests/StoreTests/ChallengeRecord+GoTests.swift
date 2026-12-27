import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Goes counted on the phone")
struct ChallengeRecordGoTests {
    private let now = Date(timeIntervalSince1970: 1_798_396_000.4)

    private func challenge(_ kind: String, score: Double? = nil) throws -> ChallengeRecord {
        let demo = DemoFriends(now: now)
        let record: ChallengeRecord? = demo.read(
            demo.challenge(
                "1", kind, (0, 6, DemoFriends.maya),
                [demo.member(DemoFriends.sam, score.map { ["score": $0] } ?? [:]), demo.member(DemoFriends.maya)]))
        return try #require(record)
    }

    private func mine(_ challenge: ChallengeRecord?) -> Double? { challenge?.members.first(where: \.me)?.score }

    @Test("push-ups add up, the longest hang stays, and so does the fastest deck")
    func scores() throws {
        var pushUps = try challenge("push_ups", score: 44)
        pushUps.count(ChallengeGo(.add, amount: 20))
        #expect(mine(pushUps) == 64)
        var hang = try challenge("hang", score: 44)
        hang.count(ChallengeGo(.hang, amount: 30))
        #expect(mine(hang) == 44)
        hang.count(ChallengeGo(.hang, amount: 58))
        #expect(mine(hang) == 58)
        var deck = try challenge("deck")
        deck.count(ChallengeGo(.deck, amount: 900))
        deck.count(ChallengeGo(.deck, amount: 1000))
        #expect(mine(deck) == 900)
    }

    @Test("a go is named by its challenge, amount and second, and reads back the same")
    func key() throws {
        let go = ChallengeGo(.add, amount: 20, at: now)
        #expect(go.key(for: "chl_1") == "chl_1:add:20:1798396000")
        let read = try #require(ChallengeGo.read(go.key(for: "chl_1")))
        #expect(read.challengeID == "chl_1" && read.go == go)
        #expect(ChallengeGo.read("chl_1") == nil)
    }

    @Test("a go still waiting stays counted when challenges are read again, unless it was taken back")
    func waiting() throws {
        var latest = ChallengesRecord(
            invites: [], running: [try challenge("push_ups", score: 44)], past: [], trophies: [])
        let first = ChallengeGo(.add, amount: 20, at: now)
        let second = ChallengeGo(.add, amount: 10, at: now.addingTimeInterval(60))
        latest.count([("chl_1", first), ("chl_1", second), ("chl_1", second.undone), ("chl_gone", first)])
        #expect(mine(latest.running.first) == 64)
    }

    @Test("a go counts at once, waits to be sent, and can be taken back")
    func book() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let state = FriendsState(at: now)
        context.insert(state)
        state.apply(
            ChallengesRecord(invites: [], running: [try challenge("push_ups", score: 44)], past: [], trophies: []))
        let book = ChallengesBook(context: context)
        let counted = book.count(ChallengeGo(.add, amount: 20, at: now), in: "chl_1")
        #expect(mine(state.challenges.running.first) == 64)
        let entry = try #require(try context.fetch(FetchDescriptor<OutboxEntry>()).first)
        #expect(entry.kind == .playChallenge && ChallengeGo.read(entry.recordID)?.go.amount == 20)
        book.undo(counted)
        #expect(mine(state.challenges.running.first) == 44)
        #expect(try context.fetchCount(FetchDescriptor<OutboxEntry>()) == 2, "the server hears of both, in order")
    }

    @Test("two goes in the same second are both sent, as two")
    func sameSecond() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let state = FriendsState(at: now)
        context.insert(state)
        state.apply(
            ChallengesRecord(invites: [], running: [try challenge("push_ups", score: 44)], past: [], trophies: []))
        let book = ChallengesBook(context: context)
        for amount in [10, 10, 20] { book.count(ChallengeGo(.add, amount: amount, at: now), in: "chl_1") }
        #expect(mine(state.challenges.running.first) == 84)
        let sent = try context.fetch(FetchDescriptor<OutboxEntry>()).compactMap { ChallengeGo.read($0.recordID)?.go }
        #expect(sent.count == 3 && Set(sent.map(\.at)).count == 3)
    }
}
