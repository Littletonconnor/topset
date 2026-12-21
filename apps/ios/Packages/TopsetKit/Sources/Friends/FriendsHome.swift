import Contracts
import Foundation

/// What the Friends section on Home shows, worked out once from the stored
/// tab and challenges rather than on every redraw of Home (RFC 0008): the
/// challenge rows, the Friends row's line and the faces beside it.
struct FriendsHome: Equatable {
    /// Challenge rows on Home before the Friends row.
    static let shown = 2
    /// Finished workouts before the invite card first shows: never on day one.
    static let workoutsBeforeInvite = 2

    let key: Int
    let tab: FriendsTabRecord
    let rows: [ChallengeRecord]
    let news: String
    let faces: [String]

    static let empty = FriendsHome(key: 0, tab: .empty, challenges: .empty)

    init(key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord) {
        self.key = key
        self.tab = tab
        rows = Array(ChallengeRowText.ordered(challenges).prefix(Self.shown))
        news = FriendsText.homeNews(tab)
        faces = tab.people.filter { !$0.me }.map(\.displayName)
    }

    /// The invite card shows before the first friend, from the second
    /// finished workout, until the lifter closes it.
    static func showsInvite(hasFriends: Bool, closed: Bool, finished: Int) -> Bool {
        !hasFriends && !closed && finished >= workoutsBeforeInvite
    }
}
