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

    /// A level's name, "Intermediate", or "No level yet".
    static func level(_ raw: String?) -> String {
        guard let raw, let level = LiftLevel.Level(rawValue: raw) else { return "No level yet" }
        return level.rawValue.prefix(1).uppercased() + level.rawValue.dropFirst()
    }

    /// "6% in 12 weeks" for a gain of half a percent or more; nil otherwise,
    /// so a flat or falling lift shows only its level.
    static func gain(_ percent: Double?) -> String? {
        guard let percent, percent >= 0.5 else { return nil }
        return "\(Int(percent.rounded()))% in 12 weeks"
    }

    /// "52 min · Today", "Yesterday", "Dec 18".
    static func meta(minutes: Int?, localDate: String, now: Date = .now, calendar: Calendar = .current) -> String {
        let day = Self.day(localDate, now: now, calendar: calendar)
        guard let minutes, minutes > 0 else { return day }
        return "\(minutes) min · \(day)"
    }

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

    /// "Alex cheered", "Alex and Maya cheered", "Alex, Maya and 2 others cheered"; the reader is "You".
    static func cheered(_ cheerers: [CheererRecord], meID: String?) -> String? {
        let names = cheerers.map { $0.athleteID == meID ? "You" : firstName($0.displayName) }
        switch names.count {
        case 0: return nil
        case 1: return "\(names[0]) cheered"
        case 2: return "\(names[0]) and \(names[1]) cheered"
        case 3: return "\(names[0]), \(names[1]) and \(names[2]) cheered"
        default: return "\(names[0]), \(names[1]) and \(names.count - 2) others cheered"
        }
    }

    /// "245 lb × 6 @ 8", in the reader's unit and effort scale.
    static func topSet(
        _ top: FriendLiftRecord.TopSet, unit: WeightUnit = .current, effort: EffortScale = .current
    ) -> String {
        let base = "\(loadLabel(top.loadLb, unit: unit)) × \(top.reps)"
        guard let rpe = top.rpe else { return base }
        return base + effort.after(Double(rpe))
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

    /// What the lifter's own level waits on: their sex in the profile first,
    /// then a heavy enough set and a body weight.
    static func levelHint(sex: String?, effort: EffortScale = .current) -> String {
        guard sex == "female" || sex == "male" else {
            return String(
                localized: "Set your sex in You › Profile to see your level on each lift. Friends see only its name.")
        }
        let hard = effort == .rpe ? String(localized: "at RPE 8 or harder") : String(localized: "with 2 or fewer left")
        return String(
            localized:
                "Your level shows after a set of 10 reps or fewer \(hard), with a body weight logged in You › Body.")
    }

    /// "6 lifts to compare".
    static func liftCount(_ count: Int) -> String {
        count == 1 ? String(localized: "1 lift to compare") : String(localized: "\(count) lifts to compare")
    }

    /// The newest shared workout: "Sam · Workout A".
    static func latestDetail(_ workout: FriendWorkoutRecord?) -> String? {
        guard let workout else { return nil }
        return "\(firstName(workout.displayName)) · \(FriendNews.title(workout))"
    }

    /// "3.1 mi", to the tenth, and whole from 20 up, in the lifter's long unit.
    static func distance(_ metres: Double, unit: WeightUnit = .current) -> String {
        let symbol = DistanceUnit.long.symbol(unit: unit)
        let value = metres / symbol.metres
        let digits = value >= 20 ? 0 : 1
        let text = value.formatted(.number.precision(.fractionLength(0...digits)))
        return "\(text) \(symbol.rawValue)"
    }
}
