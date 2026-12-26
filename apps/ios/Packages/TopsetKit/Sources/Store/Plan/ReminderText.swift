import Contracts
import Foundation
import Training

/// What a workout reminder says, and the question Today asks before the first one.
public enum ReminderText {
    /// "Push A today", or "Workout today" with no program. After two weeks away, "An easier Push A".
    static func title(_ reminder: WorkoutReminderPlan.Reminder) -> String {
        if reminder.easyMinutes != nil {
            return reminder.day.map { String(localized: "An easier \($0)") } ?? String(localized: "An easier workout")
        }
        return reminder.day.map { String(localized: "\($0) today") } ?? String(localized: "Workout today")
    }

    static func easy(_ minutes: Int) -> String { String(localized: "Two sets a lift, about \(minutes) min") }

    /// "Leg Press first: 150 × 10", or "Leg Press first" when the lifter picks the weight.
    static func first(_ lift: Prescription) -> String {
        let first = String(localized: "\(Catalog.name(lift.exerciseID)) first")
        guard case .load(let lb) = lift.target, lb > 0, let reps = lift.reps else { return first }
        let count = [reps.min, reps.max].map { decimalText($0) }.prefix(reps.min == reps.max ? 1 : 2).joined(
            separator: "–")
        return "\(first): \(loadText(lb)) × \(count)"
    }

    /// "6 PM", "5:30 PM", "18:00".
    public static func time(_ minutes: Int, locale: Locale = .current) -> String {
        let date = Calendar.current.startOfDay(for: .now)
        let at = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date) ?? date
        let isTwelveHour = locale.hourCycle == .oneToTwelve || locale.hourCycle == .zeroToEleven
        let whole = Date.FormatStyle.dateTime.hour()
        let style = isTwelveHour && minutes % 60 == 0 ? whole : whole.minute()
        return at.formatted(style.locale(locale))
    }

    /// "Remind you at 5:30 PM?"
    public static func question(_ usual: UsualStart) -> String {
        String(localized: "Remind you at \(time(UsualStart.reminder(for: usual.weekday)))?")
    }

    /// "You start around 6 PM"
    public static func usual(_ usual: UsualStart) -> String {
        String(localized: "You start around \(time(usual.weekday))")
    }

    /// "You start workouts around 6 PM", under the question, so it says which days.
    public static func why(_ usual: UsualStart) -> String {
        String(localized: "You start workouts around \(time(usual.weekday))")
    }

    /// "Around 9 AM on weekends", when they differ.
    public static func weekends(_ usual: UsualStart) -> String? {
        guard usual.weekend != usual.weekday else { return nil }
        return String(localized: "Around \(time(usual.weekend)) on weekends")
    }
}
