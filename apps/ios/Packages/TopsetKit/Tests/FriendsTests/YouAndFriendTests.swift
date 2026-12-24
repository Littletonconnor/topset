import DesignSystem
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("You and a friend, side by side")
struct YouAndFriendTests {
    private let me = Race.Side(id: "me", name: "Sam", me: true, color: .blue, done: 2, planned: 4, metres: 0)
    private let riley = Race.Side(id: "r", name: "Riley Chen", me: false, color: .red, done: 1, planned: 3)

    @Test("a row takes no space until there is something in it")
    func rows() {
        let quiet = YouAndFriend.rows(me: me, friend: riley, sharesDays: true, record: nil)
        #expect(quiet.map(\.id) == ["Workouts this week"])
        #expect(quiet.first?.mine == "2 of 4" && quiet.first?.theirs == "1 of 3")
        var walker = riley
        walker.metres = 5000
        let record = HeadToHeadRecord(won: 3, lost: 2, tied: 1)
        #expect(YouAndFriend.rows(me: me, friend: walker, sharesDays: true, record: record).count == 3)
        #expect(
            YouAndFriend.rows(me: me, friend: walker, sharesDays: false, record: record).map(\.id)
                == ["Challenges won"], "someone who hides their days shows none")
    }
}
