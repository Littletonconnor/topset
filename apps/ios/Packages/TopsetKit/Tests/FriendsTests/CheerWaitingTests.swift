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
        let cheers = try #require(CheerWaiting(tab([riley, jo]), last: "ses_1"))
        #expect(cheers.title == "Riley and Jo cheered")
        #expect(cheers.detail == "Your last workout, Push")
        let walk = try #require(CheerWaiting(tab([jo], metres: 3000, lift: "walk"), last: "ses_1"))
        #expect(walk.detail == "Your last walk")
    }

    @Test("greets one workout: with another finished since, or no cheers, it says nothing")
    func once() {
        #expect(CheerWaiting(tab([riley]), last: "ses_2") == nil)
        #expect(CheerWaiting(tab([riley]), last: nil) == nil)
        #expect(CheerWaiting(tab([]), last: "ses_1") == nil)
    }

    @Test("stands at the first mile, then says who it was from")
    func flag() throws {
        let place = FriendsText.distance(CheerWaiting.flagAt)
        let one = try #require(CheerWaiting(tab([riley]), last: "ses_1"))
        #expect(one.line(after: 0) == "Riley’s cheer is at \(place)")
        #expect(one.line(after: CheerWaiting.flagAt) == "Riley cheered")
        let two = try #require(CheerWaiting(tab([riley, jo]), last: "ses_1"))
        #expect(two.line(after: 10) == "Cheers from Riley and Jo are at \(place)")
    }
}
