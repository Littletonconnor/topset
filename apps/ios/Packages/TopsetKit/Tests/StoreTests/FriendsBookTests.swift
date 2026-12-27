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

    @Test("a lifter with weights still off is told, and OK shows them")
    func tellsAboutWeights() throws {
        let state = try seededState()
        #expect(!state.tellsAboutWeights, "not before the server has said what they share")
        state.apply(weightsOff)
        #expect(state.tellsAboutWeights)
        book.shareWeights(at: now)
        #expect(!state.tellsAboutWeights)
        #expect(state.sharing.weights)
        #expect(outbox.map(\.kind) == [.putFriendSharing])
    }

    @Test("weights stay off until a day after the lifter was told")
    func sharesOnceTold() throws {
        let state = try seededState()
        state.apply(weightsOff)
        #expect(!book.shareWeightsOnceTold(at: now), "never before they were told")
        book.toldAboutWeights(at: now)
        book.toldAboutWeights(at: now.addingTimeInterval(20 * 3600))
        #expect(!book.shareWeightsOnceTold(at: now.addingTimeInterval(23 * 3600)))
        #expect(!state.sharing.weights)
        #expect(outbox.isEmpty)
        #expect(book.shareWeightsOnceTold(at: now.addingTimeInterval(24 * 3600)), "from the first time they saw it")
        #expect(state.sharing.weights)
        #expect(state.weightsToldAt == nil, "so weights turned off in an older app are told of again")
    }

    @Test("moving another switch doesn't show weights")
    func otherSwitch() throws {
        let state = try seededState()
        state.apply(weightsOff)
        var sharing = weightsOff
        sharing.days = false
        book.setSharing(sharing, at: now)
        #expect(state.tellsAboutWeights)
        #expect(!state.sharing.weights)
    }

    @Test("someone who keeps strength private isn't told, and stays private")
    func strengthOff() throws {
        let state = try seededState()
        state.apply(FriendSharingRecord(days: true, workouts: true, strength: false, weights: false))
        #expect(!state.tellsAboutWeights)
        #expect(!FriendsState.nextFriendSeesWeights(state))
        book.shareWeights(at: now)
        #expect(!state.sharing.weights)
    }

    @Test("with no friends yet, the sheet that adds one says it instead")
    func firstFriend() throws {
        let state = try seededState()
        state.apply(weightsOff)
        book.remove("ath_alex", at: now)
        #expect(!state.tellsAboutWeights)
        #expect(state.holdsWeightsBack)
        #expect(FriendsState.nextFriendSeesWeights(state))
    }
}
