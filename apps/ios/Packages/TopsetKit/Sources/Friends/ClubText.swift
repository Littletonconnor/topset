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

    /// "Dawn milers · 12.4 of 40 mi", or "2 invites", for the row on the Friends tab.
    static func row(_ clubs: ClubsRecord, unit: WeightUnit = .current) -> String? {
        let invites = clubs.clubs.filter { $0.state == .invited }.count
        if invites > 0 { return invites == 1 ? "1 invite" : "\(invites) invites" }
        guard let first = clubs.clubs.first else { return nil }
        let more = clubs.clubs.count > 1 ? " + \(clubs.clubs.count - 1) more" : ""
        return
            "\(first.name) · \(number(first.metres, unit: unit)) of \(ChallengeText.distance(first.goalM, unit: unit))"
            + more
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
