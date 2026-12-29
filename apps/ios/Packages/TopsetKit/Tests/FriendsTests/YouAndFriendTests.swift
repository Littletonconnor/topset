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
        let quiet = YouAndFriend(me: me, friend: riley, sharesDays: true, record: nil).rows
        #expect(quiet.map(\.id) == ["This week"])
        #expect(quiet.first?.mine == "2 of 4" && quiet.first?.theirs == "1 of 3")
        var walker = riley
        walker.metres = 5000
        let record = HeadToHeadRecord(won: 3, lost: 2, tied: 1)
        #expect(YouAndFriend(me: me, friend: walker, sharesDays: true, record: record).rows.count == 3)
        let months = YouAndFriend(
            me: me, friend: riley, sharesDays: true, record: nil, months: .init(mine: 44, theirs: 42)
        ).rows
        #expect(months.map(\.id) == ["This week", "Last 3 months"])
        #expect(months.last?.mine == "44" && months.last?.theirs == "42")
        #expect(
            YouAndFriend(me: me, friend: walker, sharesDays: false, record: record).rows.map(\.id)
                == ["Challenges won"], "someone who hides their days shows none")
    }
}
