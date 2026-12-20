import Contracts
import Foundation
import Store
import Training

/// Every line the running club screens write, kept apart from the views so
/// each wording is tested. Distance reads in miles, or kilometres for a lifter
/// on kilograms; nobody is ranked.
enum ClubText {
    /// "12.4 of 40 mi this month".
    static func month(_ club: ClubRecord, unit: WeightUnit = .current) -> String {
        "\(number(club.metres, unit: unit)) of \(ChallengeText.distance(club.goalM, unit: unit)) this month"
    }

    /// "Reached", or "27.6 mi to go".
    static func toGo(_ club: ClubRecord, unit: WeightUnit = .current) -> String {
        let left = club.goalM - club.metres
        return left <= 0 ? "Reached" : "\(ChallengeText.distance(left, unit: unit)) to go"
    }

    /// How full the month's bar is, 0 to 1.
    static func fill(_ club: ClubRecord) -> Double {
        club.goalM > 0 ? min(1, max(0, club.metres / club.goalM)) : 0
    }

    /// "Ana invited you", for an invite.
    static func invite(_ club: ClubRecord) -> String {
        "\(FriendsText.firstName(club.invitedBy ?? "A friend")) invited you"
    }

    /// "8 people", "1 person"; the invited aren't counted.
    static func people(_ club: ClubRecord) -> String {
        let count = club.members.filter { $0.state == .joined }.count
        return count == 1 ? "1 person" : "\(count) people"
    }

    /// The Friends tab's Running clubs row: "Dawn milers · 12.4 of 40 mi" with one club, "2 clubs" with
    /// several, "· 1 invite" added while one waits, and what a club is with none.
    static func row(_ clubs: ClubsRecord, unit: WeightUnit = .current) -> String {
        let invites = clubs.clubs.filter { $0.state == .invited }.count
        let joined = clubs.clubs.filter { $0.state == .joined }
        let invitesText = invites == 1 ? "1 invite" : "\(invites) invites"
        let clubsText: String? =
            switch joined.count {
            case 0: nil
            case 1:
                joined.first.map {
                    "\($0.name) · \(number($0.metres, unit: unit)) of \(ChallengeText.distance($0.goalM, unit: unit))"
                }
            default: "\(joined.count) clubs"
            }
        switch (clubsText, invites) {
        case (nil, 0): return "Run a monthly miles goal together"
        case (nil, _): return invitesText
        case (let text?, 0): return text
        case (let text?, _): return "\(text) · \(invitesText)"
        }
    }

    /// How many clubs a lifter can be in at once.
    static let clubsMax = 3
    /// How many people a club holds, the invited included.
    static let peopleMax = 30

    /// "Made by Ana · 4 in".
    static func madeBy(_ club: ClubRecord) -> String {
        let count = club.members.filter { $0.state == .joined }.count
        guard let maker = club.maker else { return "\(count) in" }
        let made = club.members.contains { $0.me && $0.displayName == maker } ? "you" : FriendsText.firstName(maker)
        return "Made by \(made) · \(count) in"
    }

    /// "11 days left · about 0.4 mi a day each", or nil once reached or on the month's last day.
    static func pace(_ club: ClubRecord, today: String, unit: WeightUnit = .current) -> String? {
        let left = club.goalM - club.metres
        let people = max(1, club.members.filter { $0.state == .joined }.count)
        guard left > 0, let days = daysLeft(month: club.month, today: today), days > 0 else { return nil }
        let each = left / Double(people) / Double(days)
        let dayWord = days == 1 ? "1 day left" : "\(days) days left"
        return "\(dayWord) · about \(ChallengeText.distance(each, unit: unit)) a day each"
    }

    /// Days left in the month after today, today counted.
    static func daysLeft(month: String, today: String) -> Int? {
        guard let date = LocalDate.date(from: today, calendar: .current),
            let range = Calendar.current.range(of: .day, in: .month, for: date),
            today.hasPrefix(month)
        else { return nil }
        return range.count - Calendar.current.component(.day, from: date) + 1
    }

    /// "12.1 mi · 3 runs · last ran Tuesday", or "No runs this month".
    static func member(_ member: ClubMemberRecord, today: String, unit: WeightUnit = .current) -> String {
        let runs = member.runs ?? []
        guard member.metres > 0, let last = runs.last else { return "No runs this month" }
        let count = runs.count == 1 ? "1 run" : "\(runs.count) runs"
        return
            "\(ChallengeText.distance(member.metres, unit: unit)) · \(count) · last ran \(day(last.localDate, today: today))"
    }

    /// "Invited by Ana · Dec 18", and whether they answered.
    static func invited(_ member: ClubMemberRecord, today: String) -> String {
        let by = member.invitedBy.map { "Invited by \(FriendsText.firstName($0))" } ?? "Invited"
        let on = member.invitedOn.map { " · \(day($0, today: today))" } ?? ""
        return by + on
    }

    /// "Waiting" or "Not now".
    static func answer(_ member: ClubMemberRecord) -> String {
        member.state == .declined ? "Not now" : "Waiting"
    }

    /// "today", "yesterday", "Tuesday" within the week, else "Dec 3".
    static func day(_ localDate: String, today: String) -> String {
        guard let date = LocalDate.date(from: localDate, calendar: .current),
            let now = LocalDate.date(from: today, calendar: .current)
        else { return localDate }
        let days = Calendar.current.dateComponents([.day], from: date, to: now).day ?? 0
        switch days {
        case 0: return "today"
        case 1: return "yesterday"
        case 2..<7: return date.formatted(.dateTime.weekday(.wide))
        default: return date.formatted(.dateTime.month(.abbreviated).day())
        }
    }

    /// "Closes December 31 unless someone runs".
    static func closing(_ club: ClubRecord) -> String? {
        guard let closes = club.closesOn, let date = LocalDate.date(from: closes, calendar: .current) else {
            return nil
        }
        return
            "Nobody has run here for two months. It closes \(date.formatted(.dateTime.month(.wide).day())) unless someone runs."
    }

    /// "You: 9.6 mi · last ran today", for a club's card on Running clubs.
    static func mine(_ club: ClubRecord, today: String, unit: WeightUnit = .current) -> String? {
        guard let me = club.members.first(where: \.me) else { return nil }
        guard me.metres > 0, let last = me.runs?.last else { return "You: no runs yet this month" }
        return "You: \(ChallengeText.distance(me.metres, unit: unit)) · last ran \(day(last.localDate, today: today))"
    }

    /// One run in a member's month: "4.2 mi · 8:51 /mi".
    static func run(_ day: ClubRunDayRecord, unit: WeightUnit = .current) -> String {
        let distance = ChallengeText.distance(day.metres, unit: unit)
        let runUnit = RunUnit(unit)
        guard let pace = RunRecords.pace(metres: day.metres, seconds: day.seconds, unit: runUnit) else {
            return distance
        }
        return "\(distance) · \(timeText(pace)) /\(runUnit.rawValue)"
    }

    /// Last month's result, shown for the first 3 days of a month: "Reached November's 40 mi".
    static func lastMonth(_ club: ClubRecord, today: String) -> ClubMonthRecord? {
        guard let day = Int(today.suffix(2)), day <= 3, let last = club.months.first else { return nil }
        return last
    }

    /// "Reached November's 40 mi · 43.1 mi together", or "31.2 of November's 40 mi".
    static func result(_ month: ClubMonthRecord, unit: WeightUnit = .current) -> String {
        let name = monthName(month.month)
        let goal = ChallengeText.distance(month.goalM, unit: unit)
        return month.reached
            ? "Reached \(name)'s \(goal) · \(ChallengeText.distance(month.metres, unit: unit)) together"
            : "\(number(month.metres, unit: unit)) of \(name)'s \(goal)"
    }

    /// "Your part: 9.6 mi".
    static func part(_ month: ClubMonthRecord, unit: WeightUnit = .current) -> String? {
        month.mineM.map { "Your part: \(ChallengeText.distance($0, unit: unit))" }
    }

    /// "December · 41.2 of 40 mi", for a finished month.
    static func pastMonth(_ month: ClubMonthRecord, unit: WeightUnit = .current) -> String {
        "\(monthName(month.month)) · \(number(month.metres, unit: unit)) of \(ChallengeText.distance(month.goalM, unit: unit))"
    }

    /// "December" for "2026-12"; the year too when it isn't this one.
    static func monthName(_ month: String, now: Date = .now) -> String {
        guard let date = LocalDate.date(from: "\(month)-01", calendar: .current) else { return month }
        let thisYear = Calendar.current.component(.year, from: now) == Calendar.current.component(.year, from: date)
        return thisYear
            ? date.formatted(.dateTime.month(.wide))
            : date.formatted(.dateTime.month(.wide).year())
    }

    /// The distance's number alone, "12.4", in the lifter's long unit.
    static func number(_ metres: Double, unit: WeightUnit = .current) -> String {
        let value = DistanceUnit.long.value(ofMetres: metres, unit: unit)
        var text = String(format: "%.1f", value)
        if text.hasSuffix(".0") { text.removeLast(2) }
        return text
    }

    /// "mi" or "km".
    static func unitSymbol(_ unit: WeightUnit = .current) -> String {
        DistanceUnit.long.symbol(unit: unit).rawValue
    }
}
