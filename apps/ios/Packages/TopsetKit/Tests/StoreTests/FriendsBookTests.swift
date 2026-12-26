import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Friends book")
struct FriendsBookTests {
    let container: ModelContainer
    let book: FriendsBook
    let now = Date(timeIntervalSince1970: 1_797_100_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
    }

    private var outbox: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    private func workout(_ athlete: String, session: String) throws -> FriendWorkoutRecord {
        let json = """
            {"session_id":"\(session)","athlete_id":"\(athlete)","display_name":"Alex","name":"Pull A",
             "local_date":"2026-12-18","minutes":52,"lifts":[]}
            """
        return try WireFormat.decoder().decode(FriendWorkoutRecord.self, from: Data(json.utf8))
    }

    private func person(_ id: String, me: Bool = false) throws -> FriendRecord {
        let json = """
            {"athlete_id":"\(id)","display_name":"\(id)","me":\(me),"friends_since":null,"week":{"trained":2,"planned":3}}
            """
        return try WireFormat.decoder().decode(FriendRecord.self, from: Data(json.utf8))
    }

    /// A tab with the reader, Alex and one of Alex's workouts, as sync stores it.
    private func seed() throws -> FriendWorkoutRecord {
        let alex = try workout("ath_alex", session: "ses_1")
        let state = FriendsState(at: now)
        container.mainContext.insert(state)
        state.apply(
            FriendsTabRecord(
                people: [try person("ath_me", me: true), try person("ath_alex")], latest: [alex], strength: []),
            at: now)
        try container.mainContext.save()
        return alex
    }

    @Test("the tab shows only once there is a friend on it")
    func hasFriends() throws {
        let state = FriendsState(at: now)
        state.apply(FriendsTabRecord(people: [try person("ath_me", me: true)], latest: [], strength: []), at: now)
        #expect(!state.hasFriends)
        state.apply(
            FriendsTabRecord(
                people: [try person("ath_me", me: true), try person("ath_alex")], latest: [], strength: []),
            at: now)
        #expect(state.hasFriends)
    }

    @Test("removing a friend takes them off the tab and hides the tab")
    func removes() throws {
        _ = try seed()
        book.remove("ath_alex", at: now)
        let state = try #require(book.state())
        #expect(state.tab.people.map(\.athleteID) == ["ath_me"])
        #expect(state.tab.latest.isEmpty)
        #expect(!state.hasFriends)
        #expect(outbox.map(\.kind) == [.removeFriend])
    }

    @Test("a report blocks too and carries its own id and reason")
    func reports() throws {
        _ = try seed()
        book.report("ath_alex", reason: .spam, at: now)
        let entry = try #require(outbox.first)
        #expect(entry.kind == .reportFriend)
        let parts = entry.recordID.split(separator: ":").map(String.init)
        #expect(parts.count == 3)
        #expect(parts[0] == "ath_alex")
        #expect(parts[1].hasPrefix("frp_"))
        #expect(parts[2] == "spam")
        #expect(book.state()?.hasFriends == false)
    }

    @Test("sharing saves on the phone first, and weights stay off until the server has answered")
    func shares() {
        #expect(FriendSharingRecord.defaults.weights == false)
        book.setSharing(FriendSharingRecord(days: true, workouts: false, strength: true, weights: true), at: now)
        #expect(book.state()?.sharing.workouts == false)
        #expect(book.state()?.sharing.weights == true)
        #expect(outbox.map(\.kind) == [.putFriendSharing])
    }

    private func seededState() throws -> FriendsState {
        _ = try seed()
        return try #require(book.state())
    }

    private var weightsOff: FriendSharingRecord {
        FriendSharingRecord(days: true, workouts: true, strength: true, weights: false)
    }

    @Test("a lifter with friends and weights off is asked once, and a yes turns them on")
    func asksForWeights() throws {
        let state = try seededState()
        #expect(!state.asksForWeights, "not before the server has said what they share")
        state.apply(weightsOff)
        #expect(state.asksForWeights)
        #expect(!state.sharesWeightsOnAdding, "a yes would show the friends already there too")
        book.answerWeights(true, at: now)
        #expect(!state.asksForWeights)
        #expect(state.sharing.weights)
        #expect(outbox.map(\.kind) == [.putFriendSharing])
    }

    @Test("a no is remembered and sends nothing")
    func declinesWeights() throws {
        let state = try seededState()
        state.apply(weightsOff)
        book.answerWeights(false, at: now)
        #expect(!state.asksForWeights)
        #expect(!state.sharing.weights)
        #expect(outbox.isEmpty)
    }

    @Test("turning weights off by hand is an answer; moving another switch isn't")
    func switchAnswers() throws {
        let state = try seededState()
        var sharing = weightsOff
        sharing.days = false
        state.apply(weightsOff)
        book.setSharing(sharing, at: now)
        #expect(state.asksForWeights)
        sharing.weights = true
        book.setSharing(sharing, at: now)
        sharing.weights = false
        book.setSharing(sharing, at: now)
        #expect(!state.asksForWeights)
    }

    @Test("someone who keeps strength private isn't asked for weights")
    func strengthOff() throws {
        let state = try seededState()
        state.apply(FriendSharingRecord(days: true, workouts: true, strength: false, weights: false))
        #expect(!state.asksForWeights)
    }

    @Test("a first friend turns weights on for a lifter who never chose")
    func firstFriend() throws {
        let state = try seededState()
        state.apply(weightsOff)
        book.remove("ath_alex", at: now)
        #expect(state.sharesWeightsOnAdding)
        book.answerWeights(false, at: now)
        #expect(!state.sharesWeightsOnAdding)
    }
}
