import Contracts
import Foundation
import Store

/// What a board draws beyond the score: the week day by day, a duel's climb
/// week by week, a league's last week and season, and who trained today.
extension ChallengeBoardText {
    /// One day of the running week on a workouts duel.
    struct WeekDay: Hashable {
        /// "M", "T", …
        let letter: String
        let trained: Bool
        let today: Bool
        /// Still to come this week.
        let ahead: Bool
    }

    private static let letters = ["M", "T", "W", "T", "F", "S", "S"]

    /// Monday to Sunday of today's week, each marked trained or not, today and days ahead.
    static func weekDays(_ member: ChallengeMemberRecord, today: String, calendar: Calendar = .iso) -> [WeekDay] {
        guard let now = LocalDate.date(from: today, calendar: calendar) else { return [] }
        let weekday = (calendar.component(.weekday, from: now) + 5) % 7
        let trained = Set(member.days ?? [])
        return (0..<7).map { index in
            let date = calendar.date(byAdding: .day, value: index - weekday, to: now) ?? now
            let text = LocalDate.string(for: date, calendar: calendar)
            return WeekDay(
                letter: letters[index], trained: trained.contains(text), today: index == weekday,
                ahead: index > weekday)
        }
    }

    /// One point of a duel's climb: weeks in, and the gain then in percent.
    struct ClimbPoint: Hashable {
        let week: Double
        let gain: Double
    }

    /// A duel's climb from nothing at the start, one point at the end of each week so far.
    static func climb(_ member: ChallengeMemberRecord) -> [ClimbPoint] {
        [ClimbPoint(week: 0, gain: 0)]
            + (member.gainWeeks ?? []).enumerated().map { ClimbPoint(week: Double($0.offset + 1), gain: $0.element) }
    }

    /// How many weeks a duel runs.
    static func weeks(_ challenge: ChallengeRecord) -> Int {
        guard let start = LocalDate.date(from: challenge.startsOn), let end = LocalDate.date(from: challenge.endsOn)
        else { return 4 }
        let days = (Calendar.current.dateComponents([.day], from: start, to: end).day ?? 27) + 1
        return max(1, Int((Double(days) / 7).rounded()))
    }

    /// "Usual for Intermediate", for the dashed line.
    static func usualLabel(_ member: ChallengeMemberRecord?) -> String {
        "Usual for \(FriendsText.level(member?.level))"
    }

    /// The league table so far, ranked the way the season champion is: most season points
    /// (each member's best 10 weeks), then most weeks won, names breaking ties.
    static func season(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { $0.state == .joined }.sorted {
            let left = ($0.seasonPoints ?? 0, $0.weeksWon ?? 0)
            let right = ($1.seasonPoints ?? 0, $1.weeksWon ?? 0)
            return left == right ? $0.displayName < $1.displayName : left > right
        }
    }

    /// The season's top 3, and the reader when further down.
    static func seasonShown(_ table: [ChallengeMemberRecord]) -> [ChallengeMemberRecord] {
        let top = Array(table.prefix(3))
        guard !top.contains(where: \.me), let me = table.first(where: \.me) else { return top }
        return top + [me]
    }

    /// "2 weeks won · 960 points".
    static func seasonLine(_ member: ChallengeMemberRecord) -> String {
        let won = member.weeksWon ?? 0
        let weeks = won == 1 ? "1 week won" : "\(won) weeks won"
        return "\(weeks) · \(ChallengeText.points(member.seasonPoints ?? 0))"
    }

    /// "Week of Dec 15".
    static func weekOf(_ week: LastWeekRecord) -> String {
        guard let date = LocalDate.date(from: week.from) else { return "Last week" }
        return "Week of \(date.formatted(.dateTime.month(.abbreviated).day()))"
    }

    /// Who in a group goal trained today, the reader left out.
    static func trainedToday(_ challenge: ChallengeRecord, today: String) -> [ChallengeMemberRecord] {
        challenge.members.filter { !$0.me && $0.state == .joined && ($0.days ?? []).contains(today) }
    }

    /// "Maya, Riley and 1 more".
    static func names(_ members: [ChallengeMemberRecord]) -> String {
        let first = members.prefix(2).map { FriendsText.firstName($0.displayName) }
        let rest = members.count - first.count
        switch (first.count, rest) {
        case (1, _): return first[0]
        case (2, 0): return "\(first[0]) and \(first[1])"
        case (2, _): return "\(first[0]), \(first[1]) and \(rest) more"
        default: return ""
        }
    }
}
