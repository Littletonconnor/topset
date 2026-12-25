import Contracts
import Foundation
import Store
import Training

/// Every line the Friends screens write from a friend's numbers, kept apart
/// from the views so each wording is tested.
enum FriendsText {
    /// "3 of 4 days", "3 days" with no plan, nil when they don't share days.
    static func week(_ week: FriendWeekRecord?) -> String? {
        guard let week else { return nil }
        let days = week.trained == 1 ? "1 day" : "\(week.trained) days"
        guard let planned = week.planned, planned > 0 else { return days }
        return "\(week.trained) of \(planned) days"
    }

    /// "95 min", how long someone's cardio took.
    static func minutes(_ minutes: Int) -> String { String(localized: "\(minutes) min") }

    /// A level's name, "Intermediate", or "No level yet".
    static func level(_ raw: String?) -> String {
        guard let raw, let level = LiftLevel.Level(rawValue: raw) else { return "No level yet" }
        return level.rawValue.prefix(1).uppercased() + level.rawValue.dropFirst()
    }

    /// "Today", "Yesterday", "Dec 18".
    static func day(_ localDate: String, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let date = LocalDate.date(from: localDate, calendar: calendar) else { return localDate }
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return "Yesterday"
        }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// "Alex", "Alex and Maya", "Alex, Maya and 2 others"; nil for nobody.
    static func everyone(_ names: [String]) -> String? {
        switch names.count {
        case 0: nil
        case 1: names[0]
        case 2: "\(names[0]) and \(names[1])"
        case 3: "\(names[0]), \(names[1]) and \(names[2])"
        default: "\(names[0]), \(names[1]) and \(names.count - 2) others"
        }
    }

    /// The first word of a display name, for tight rows: "Alex".
    static func firstName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    /// "Friends since September", or with the year once it isn't this one.
    static func since(_ date: Date?, now: Date = .now, calendar: Calendar = .current) -> String? {
        guard let date else { return nil }
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        let month = sameYear ? date.formatted(.dateTime.month(.wide)) : date.formatted(.dateTime.month(.wide).year())
        return "Friends since \(month)"
    }

    /// The initial on a friend's face: "A".
    static func initial(_ name: String) -> String {
        name.first.map { String($0).uppercased() } ?? "?"
    }

    /// "3.1 mi", to the tenth, and whole from 20 up, in the lifter's long unit.
    ///
    /// - Parameter tenths: keep the tenth past 20 too, where two distances are compared.
    static func distance(_ metres: Double, tenths: Bool = false, unit: WeightUnit = .current) -> String {
        let symbol = DistanceUnit.long.symbol(unit: unit)
        let value = metres / symbol.metres
        let digits = value >= 20 && !tenths ? 0 : 1
        let text = value.formatted(.number.precision(.fractionLength(0...digits)))
        return "\(text) \(symbol.rawValue)"
    }

    /// How far one is past the other in metres, from each distance to the tenth it is
    /// written to, so 6.4 mi and 3.2 mi are 3.2 mi apart whatever was rounded away.
    static func gap(_ metres: Double, past other: Double, unit: WeightUnit = .current) -> Double {
        let tenth = DistanceUnit.long.symbol(unit: unit).metres / 10
        let tenths = { (metres: Double) in (metres / tenth).rounded(.toNearestOrEven) }
        return (tenths(metres) - tenths(other)) * tenth
    }
}
