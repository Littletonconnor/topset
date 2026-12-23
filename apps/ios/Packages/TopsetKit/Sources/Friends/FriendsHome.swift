import Contracts
import Foundation
import Store

/// What Friends on Today shows, worked out once from the stored tab and
/// challenges rather than on every redraw of Home (RFC 0008): everyone's
/// bar, the trail, the last friend who trained, a race asked for, and one just won or lost.
struct FriendsHome: Equatable {
    /// Finished workouts before the invite card first shows: never on day one.
    static let workoutsBeforeInvite = 2

    let key: Int
    /// The day the rows were worked out for, which their lines read.
    let today: String
    let tab: FriendsTabRecord
    /// Friends asking the lifter to race.
    let invites: [Race]
    /// A race that just ended and hasn't been opened.
    let result: ChallengeResultRecord?
    let own: OwnWeek
    let week: FriendsWeek
    /// Fresh cheers on the lifter's own workout, which lead the card's last line.
    let cheers: CheersText?
    /// The friend who trained with the lifter's cheer, else the one who trained last.
    let latest: FriendWorkoutRecord?
    /// `latest` is a workout the lifter's cheer was waiting for.
    let landed: Bool
    /// The lifter's planned workouts are done: their full bar has a page of its own.
    let full: FullBar?

    static let empty = FriendsHome(key: -1, tab: .empty, challenges: .empty, today: "")

    init(
        key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, today: String,
        seen: Set<String> = [], own: OwnWeek = OwnWeek(), sharesDays: Bool = true
    ) {
        self.key = key
        self.today = today
        self.tab = tab
        self.own = own
        week = FriendsWeek(tab: tab, own: own, monday: Self.monday(of: today), sharesDays: sharesDays)
        let week = self.week
        invites = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .asked }
        result = Self.unseen(challenges, seen: seen, today: today)
        cheers = CheersText(tab, today: today)
        let landed = FriendNews.landed(tab, today: today)
        self.landed = landed != nil
        full = FullBar(week, monday: Self.monday(of: today))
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

    /// Results this recent show on Today and Friends until opened; older ones only in Past races.
    static let freshResultDays = 14

    /// The newest race result not yet seen, from the last two weeks.
    static func unseen(_ challenges: ChallengesRecord, seen: Set<String>, today: String) -> ChallengeResultRecord? {
        guard let day = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -freshResultDays, to: day)
        else { return nil }
        let since = LocalDate.string(for: cutoff)
        return challenges.past.first {
            ($0.kind == .week || $0.kind == .miles) && !seen.contains($0.id) && $0.to >= since
        }
    }
}
