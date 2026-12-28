import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@Suite("Friends who just joined")
struct JoinedFriendsTests {
    private let today = "2026-12-28"

    /// A friend, `ago` days back.
    private func friend(
        _ id: String, _ name: String, ago: Double = 0, joinedYou: Bool = true
    ) throws -> FriendRecord {
        let day = try #require(LocalDate.date(from: today))
        return FriendRecord(
            athleteID: id, displayName: name, me: false, friendsSince: day.addingTimeInterval(-ago * 86400),
            joinedYou: joinedYou, week: FriendWeekRecord(trained: 0, planned: nil))
    }

    private func joined(_ friends: [FriendRecord], seen: String = "") -> JoinedFriends? {
        let me = FriendRecord(athleteID: "me", displayName: "Connor", me: true, friendsSince: nil, week: nil)
        return JoinedFriends(
            FriendsTabRecord(people: [me] + friends, latest: [], strength: []), seen: seen, today: today)
    }

    @Test("Sam joins, and Today says so until it is tapped, once")
    func once() throws {
        let sam = try friend("sam", "Sam Lee")
        let news = try #require(joined([sam]))
        #expect(news.title == "Sam joined")
        #expect(news.detail(sharesDays: true) == "You can see each other’s workouts now")
        #expect(news.button == "Challenge Sam")
        #expect(news.start.friendID == "sam" && news.start.others.isEmpty)
        #expect(joined([sam], seen: news.seenNow) == nil)
    }

    @Test("a friend the lifter added, one from before, and one who joined over a week ago are no news")
    func quiet() throws {
        #expect(joined([try friend("a", "Alex", joinedYou: false)]) == nil)
        #expect(joined([try friend("b", "Ben", ago: 8)]) == nil)
        #expect(joined([]) == nil)
    }

    @Test("two who joined are said together and challenged together, and a later one alone")
    func several() throws {
        let sam = try friend("sam", "Sam", ago: 2)
        let riley = try friend("riley", "Riley", ago: 1)
        let both = try #require(joined([riley, sam]))
        #expect(both.title == "Sam and Riley joined" && both.button == "Challenge them")
        #expect(both.start.friendID == "sam" && both.start.others == ["riley"])
        #expect(both.start.id != RaceStart(friendID: "sam").id)
        let next = try #require(joined([riley, sam, try friend("jo", "Jo")], seen: both.seenNow))
        #expect(next.title == "Jo joined")
        // Tapping this one never brings the first two back.
        #expect(joined([riley, sam, try friend("jo", "Jo")], seen: next.seenNow) == nil)
    }

    @Test("someone with no name yet is a friend, never the server's stand-in")
    func unnamed() throws {
        let one = try #require(joined([try friend("x", "Lifter")]))
        #expect(one.title == "A friend joined" && one.button == "Challenge them")
        let two = try #require(joined([try friend("x", "Lifter"), try friend("sam", "Sam")]))
        #expect(two.title == "2 friends joined")
    }

    @Test("someone who said yes when asked is news to the lifter who asked them")
    func saidYes() throws {
        var kim = try friend("kim", "Kim", joinedYou: false)
        kim.saidYes = true
        let news = try #require(joined([kim]))
        #expect(news.title == "You and Kim are friends" && news.button == "Challenge Kim")
        #expect(news.detail(sharesDays: false) == "They said yes")
        #expect(try #require(joined([kim, try friend("sam", "Sam")])).title == "You’re friends with Kim and Sam")
        kim.displayName = "Lifter"
        #expect(try #require(joined([kim])).title == "You have a new friend")
    }

    @Test("a side that hides its workouts is not said to show them")
    func hidden() throws {
        var hides = try friend("sam", "Sam")
        hides.week = nil
        let news = try #require(joined([hides]))
        #expect(news.detail(sharesDays: true) == "They opened your link")
        let open = try #require(joined([try friend("sam", "Sam")]))
        #expect(open.detail(sharesDays: false) == "They opened your link")
    }
}
