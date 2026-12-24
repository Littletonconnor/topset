import Contracts
import Foundation
import Store

/// What Friends on Today shows, worked out once from the stored tab and
/// challenges rather than on every redraw of Home (RFC 0008): the
/// closest challenge, everyone's week for the row of faces, and the lifter's full bar.
struct FriendsHome: Equatable {
    /// Finished workouts before the invite row first shows: never on day one.
    static let workoutsBeforeInvite = 2

    let key: Int
    /// The day the rows were worked out for, which their lines read.
    let today: String
    /// The challenge under way with the least between the two of you.
    let race: Race?
    let own: OwnWeek
    let week: FriendsWeek
    /// The lifter's planned workouts are done: their full bar has a page of its own.
    let full: FullBar?

    static let empty = FriendsHome(key: -1, tab: .empty, challenges: .empty, today: "")

    init(
        key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, today: String,
        own: OwnWeek = OwnWeek(), sharesDays: Bool = true
    ) {
        self.key = key
        self.today = today
        self.own = own
        week = FriendsWeek(tab: tab, own: own, monday: Self.monday(of: today), sharesDays: sharesDays)
        let week = self.week
        race = challenges.running.compactMap { Race($0, week: week) }.filter { $0.from <= today && $0.to >= today }
            .min { $0.gap < $1.gap }
        full = FullBar(week, monday: Self.monday(of: today))
    }

    private static func monday(of today: String) -> String {
        LocalDate.date(from: today).map { FriendsWeek.monday(of: $0) } ?? ""
    }

    /// The invite row shows before the first friend, from the second
    /// finished workout, until the lifter closes it.
    static func showsInvite(hasFriends: Bool, closed: Bool, finished: Int) -> Bool {
        !hasFriends && !closed && finished >= workoutsBeforeInvite
    }

    /// Results this recent show on Today and Friends until opened; older ones only in Past challenges.
    static let freshResultDays = 14

    /// The newest result between two not yet seen, from the last two weeks.
    static func unseen(_ challenges: ChallengesRecord, seen: Set<String>, today: String) -> ChallengeResultRecord? {
        guard let day = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -freshResultDays, to: day)
        else { return nil }
        let since = LocalDate.string(for: cutoff)
        return challenges.past.first {
            [.week, .duel, .miles, .minutes].contains($0.kind) && !seen.contains($0.id) && $0.to >= since
        }
    }
}
