import Contracts
import Foundation
import Store

/// What Friends on Today shows, worked out once from the stored tab and
/// challenges rather than on every redraw of Home (RFC 0008): the
/// closest challenge, everyone's week for the row of faces, and the lifter's full bar.
struct FriendsHome: Equatable {
    let key: Int
    /// The day the rows were worked out for, which their lines read.
    let today: String
    /// The challenge under way with the least between the two of you.
    let race: Race?
    let own: OwnWeek
    let week: FriendsWeek
    /// The lifter's planned workouts are done: their full bar has a page of its own.
    let full: FullBar?
    /// Nil until the leaderboard is on the phone.
    let leaders: Leaders?
    private let tab: FriendsTabRecord
    let sharesDays: Bool

    static let empty = FriendsHome(key: -1, tab: .empty, challenges: .empty, today: "")

    init(
        key: Int, tab: FriendsTabRecord, challenges: ChallengesRecord, today: String,
        own: OwnWeek = OwnWeek(), sharesDays: Bool = true, leaders: Leaders? = nil
    ) {
        self.key = key
        self.today = today
        self.own = own
        self.leaders = leaders
        self.tab = tab
        self.sharesDays = sharesDays
        week = FriendsWeek(tab: tab, own: own, monday: Self.monday(of: today), sharesDays: sharesDays)
        let week = self.week
        race = challenges.running.compactMap { Race($0, week: week) }.filter { $0.from <= today && $0.to >= today }
            .min { $0.gap < $1.gap }
        full = FullBar(week, monday: Self.monday(of: today))
    }

    /// Friends who just joined from the lifter's link, until the card is tapped.
    func joined(seen: String) -> JoinedFriends? { JoinedFriends(tab, seen: seen, today: today) }

    private static func monday(of today: String) -> String {
        LocalDate.date(from: today).map { FriendsWeek.monday(of: $0) } ?? ""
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
            Race.Kind($0.kind) != nil && !seen.contains($0.id) && $0.to >= since
        }
    }
}
