import Contracts
import Foundation
import Store

/// What the Friends section on Home shows, worked out once from the stored
/// tab and challenges rather than on every redraw of Home (RFC 0008): the
/// challenge and monthly group rows, the Friends row's line and the faces beside it.
struct FriendsHome: Equatable {
    /// Finished workouts before the invite card first shows: never on day one.
    static let workoutsBeforeInvite = 2

    let key: Int
    /// The day the rows were worked out for, which their lines read.
    let today: String
    let tab: FriendsTabRecord
    /// The Challenges row's line: a result that just came in ("Your workouts
    /// duel with Alex is in") until it is opened, else how many are running
    /// and the soonest to end.
    let challenges: String
    /// Invites waiting on the lifter, shown as "1 new" on the Challenges row.
    let needsYou: Int
    let news: String
    let faces: [CheererRecord]

    static let empty = FriendsHome(key: -1, tab: .empty, challenges: .empty, groups: .empty, today: "")

    init(
        key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, groups: ClubsRecord, today: String,
        seen: Set<String> = []
    ) {
        self.key = key
        self.today = today
        self.tab = tab
        let items = ChallengeItem.groups(challenges, groups)
        self.challenges =
            FriendsScreen.unseen(challenges, seen: seen, today: today).map(ChallengeArrival.title)
            ?? Self.line(items, today: today)
        needsYou = items.first { $0.0 == .needsYou }?.1.count ?? 0
        // Fresh cheers on your own workout lead the Friends row until they age out.
        let cheers = CheersText(tab, today: today)
        news = cheers?.line ?? FriendsText.homeNews(tab)
        faces =
            cheers?.faces
            ?? tab.people.filter { !$0.me }.map {
                CheererRecord(athleteID: $0.athleteID, displayName: $0.displayName)
            }
    }

    /// The invite card shows before the first friend, from the second
    /// finished workout, until the lifter closes it.
    static func showsInvite(hasFriends: Bool, closed: Bool, finished: Int) -> Bool {
        !hasFriends && !closed && finished >= workoutsBeforeInvite
    }

    /// "2 running · Workouts duel with Riley · 1 day left", "1 invite waiting",
    /// or what a challenge is before there is one.
    static func line(_ items: [(ChallengeRowText.Group, [ChallengeItem])], today: String) -> String {
        let count: (ChallengeRowText.Group) -> Int = { group in items.first { $0.0 == group }?.1.count ?? 0 }
        guard let soonest = items.first(where: { $0.0 == .running })?.1.first else {
            let invites = count(.needsYou)
            if invites > 0 {
                return invites == 1
                    ? String(localized: "1 invite waiting") : String(localized: "\(invites) invites waiting")
            }
            return count(.waiting) > 0
                ? String(localized: "Waiting on a friend to accept")
                : String(localized: "A duel with one friend, or a group")
        }
        let running = count(.running)
        let first: String
        switch soonest {
        case .challenge(let challenge):
            let timing = ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
            first = "\(ChallengeRowText.title(challenge)) · \(timing)"
        case .monthly(let group):
            first = String(localized: "\(group.name) · every month")
        }
        return running == 1 ? first : String(localized: "\(running) running · \(first)")
    }
}
