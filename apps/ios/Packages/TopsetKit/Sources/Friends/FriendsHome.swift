import Contracts
import Foundation

/// What the Friends section on Home shows, worked out once from the stored
/// tab and challenges rather than on every redraw of Home (RFC 0008): the
/// challenge and monthly group rows, the Friends row's line and the faces beside it.
struct FriendsHome: Equatable {
    /// Challenge rows on Home before the Friends row.
    static let shown = 2
    /// Finished workouts before the invite card first shows: never on day one.
    static let workoutsBeforeInvite = 2

    let key: Int
    let tab: FriendsTabRecord
    let rows: [ChallengeItem]
    /// The lifter is in as many monthly groups as allowed.
    let atGroupLimit: Bool
    let news: String
    let faces: [String]

    static let empty = FriendsHome(key: 0, tab: .empty, challenges: .empty, groups: .empty)

    init(key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, groups: ClubsRecord) {
        self.key = key
        self.tab = tab
        rows = Array(ChallengeItem.ordered(challenges, groups).prefix(Self.shown))
        atGroupLimit = ClubText.atLimit(groups)
        news = FriendsText.homeNews(tab)
        faces = tab.people.filter { !$0.me }.map(\.displayName)
    }

    /// The invite card shows before the first friend, from the second
    /// finished workout, until the lifter closes it.
    static func showsInvite(hasFriends: Bool, closed: Bool, finished: Int) -> Bool {
        !hasFriends && !closed && finished >= workoutsBeforeInvite
    }
}
