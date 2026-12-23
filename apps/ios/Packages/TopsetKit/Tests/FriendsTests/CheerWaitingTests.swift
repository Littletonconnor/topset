import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Cheers waiting for the next workout")
struct CheerWaitingTests {
    private let riley = CheererRecord(athleteID: "r", displayName: "Riley Chen")
    private let jo = CheererRecord(athleteID: "j", displayName: "Jo Park")

    private func tab(_ cheers: [CheererRecord], name: String = "Push", metres: Double? = nil, lift: String = "run")
        -> FriendsTabRecord
    {
        FriendsTabRecord(
            people: [FriendRecord(athleteID: "me", displayName: "Sam", me: true)], latest: [],
            mine: [
                FriendWorkoutRecord(
                    sessionID: "ses_1", athleteID: "me", displayName: "Sam", name: name, localDate: "2026-12-21",
                    minutes: 50, metres: metres, lifts: [FriendLiftRecord(exerciseID: lift, newBest: false)],
                    cheeredBy: cheers, cheered: false)
            ], strength: [])
    }

    @Test("names who cheered and which workout")
    func names() throws {
        let cheers = try #require(CheerWaiting(tab([riley, jo]), since: ["ses_1"]))
        #expect(cheers.title == "Riley and Jo cheered")
        #expect(cheers.detail == "Your last workout, Push")
        let walk = try #require(CheerWaiting(tab([jo], metres: 3000, lift: "walk"), since: ["ses_1"]))
        #expect(walk.detail == "Your last walk")
    }

    @Test("greets one workout, and a walk since uses none up")
    func once() {
        #expect(CheerWaiting(tab([riley]), since: ["ses_2"]) == nil)
        #expect(CheerWaiting(tab([riley]), since: []) == nil)
        #expect(CheerWaiting(tab([]), since: ["ses_1"]) == nil)
        #expect(CheerWaiting(tab([riley]), since: ["ses_walk", "ses_1"])?.title == "Riley cheered")
    }
}
