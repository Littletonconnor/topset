import Contracts
import Foundation
import Store

/// What Friends on Today shows, worked out once from the stored tab and
/// challenges rather than on every redraw of Home (RFC 0008): the week's bar
/// and trail, the last friend who trained, and a challenge that needs the lifter.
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
    /// Whether a challenge just ended and its result is unopened.
    let hasResult: Bool
    let own: OwnWeek
    let week: FriendsWeek
    /// Fresh cheers on the lifter's own workout, which lead the card's last line.
    let cheers: CheersText?
    /// The friend who trained with the lifter's cheer, else the one who trained last.
    let latest: FriendWorkoutRecord?
    /// `latest` is a workout the lifter's cheer was waiting for.
    let landed: Bool
    /// Every planned workout is done: the full bar has a page of its own.
    let full: FullBar?

    static let empty = FriendsHome(key: -1, tab: .empty, challenges: .empty, groups: .empty, today: "")

    /// Challenges get a row on Today only while one waits on the lifter.
    var showsChallenges: Bool { needsYou > 0 || hasResult }

    init(
        key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, groups: ClubsRecord, today: String,
        seen: Set<String> = [], own: OwnWeek = OwnWeek(), sharesDays: Bool = true
    ) {
        self.key = key
        self.today = today
        self.tab = tab
        self.own = own
        week = FriendsWeek(tab: tab, own: own, monday: Self.monday(of: today), sharesDays: sharesDays)
        let items = ChallengeItem.groups(challenges, groups)
        let result = FriendsScreen.unseen(challenges, seen: seen, today: today)
        hasResult = result != nil
        self.challenges = result.map(ChallengeArrival.title) ?? Self.line(items, today: today)
        needsYou = items.first { $0.0 == .needsYou }?.1.count ?? 0
        cheers = CheersText(tab, today: today)
        let landed = FriendNews.landed(tab, today: today)
        self.landed = landed != nil
        full = FullBar(week, tab: tab, monday: Self.monday(of: today))
        latest =
            landed
            ?? tab.latest.first { workout in tab.people.contains { !$0.me && $0.athleteID == workout.athleteID } }
    }

    private static func monday(of today: String) -> String {
        LocalDate.date(from: today).map { FriendsWeek.monday(of: $0) } ?? ""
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
