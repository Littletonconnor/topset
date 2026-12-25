import Contracts
import Foundation

/// The words for a missed workout and for a day changed for one week: the row
/// on Today, its choices, a program day's menu and the toast after each.
public enum MissedText {
    /// "today", "Saturday": this week only, so the weekday is enough.
    public static func dayName(_ date: Date, today: Date) -> String {
        Calendar.current.isDate(date, inSameDayAs: today)
            ? String(localized: "today") : date.formatted(.dateTime.weekday(.wide))
    }

    /// "Today", "Saturday": a date standing on its own in a menu.
    public static func menuDay(_ date: Date, today: Date) -> String {
        Calendar.current.isDate(date, inSameDayAs: today)
            ? String(localized: "Today") : date.formatted(.dateTime.weekday(.wide))
    }

    /// "Move Upper A to today?", "Add Upper A to Friday?".
    public static func title(_ missed: MissedDay) -> String {
        let name = missed.day.name
        switch missed.best {
        case .move(let date): return String(localized: "Move \(name) to \(dayName(date, today: missed.today))?")
        case .join(let join): return String(localized: "Add \(name) to \(dayName(join.date, today: missed.today))?")
        case .skip: return String(localized: "Skip \(name)?")
        }
    }

    /// "It was planned for Tuesday", or what would join the next workout.
    public static func detail(_ missed: MissedDay) -> String {
        if case .join(let join) = missed.best { return joining(join) }
        return String(localized: "It was planned for \(missed.date.formatted(.dateTime.weekday(.wide)))")
    }

    /// The pill: one word.
    public static func button(_ fix: MissedDay.Fix) -> String {
        switch fix {
        case .move: String(localized: "Move")
        case .join: String(localized: "Add")
        case .skip: String(localized: "Skip")
        }
    }

    /// "Move it to today", "Add it to Friday", "Skip it".
    public static func choice(_ fix: MissedDay.Fix, today: Date) -> String {
        switch fix {
        case .move(let date): String(localized: "Move it to \(dayName(date, today: today))")
        case .join(let join): String(localized: "Add it to \(dayName(join.date, today: today))")
        case .skip: String(localized: "Skip it")
        }
    }

    /// Why to pick it, in one line.
    public static func why(_ choice: MissedDay.Choice) -> String {
        switch choice.fix {
        case .move:
            if let near = choice.near {
                return String(localized: "Right beside \(near.name), which trains the same muscles")
            }
            return choice.next.map { String(localized: "At least a full day before \($0.name)") }
                ?? String(localized: "The whole workout, this week")
        case .join(let join): return joining(join)
        case .skip: return String(localized: "The week goes on as planned")
        }
    }

    /// "Its first 2 lifts join Upper B, about 15 min more".
    private static func joining(_ join: WeekMoves.Join) -> String {
        let count = join.lifts.count
        return count == 1
            ? String(localized: "Its first lift joins \(join.day.name), about \(join.extraMinutes) min more")
            : String(localized: "Its first \(count) lifts join \(join.day.name), about \(join.extraMinutes) min more")
    }

    /// The toast: "Upper A moved to today", "Upper A added to Upper B", "Upper A skipped this week".
    public static func done(_ day: ProgramDay, _ fix: MissedDay.Fix, today: Date) -> String {
        switch fix {
        case .move(let date): String(localized: "\(day.name) moved to \(dayName(date, today: today))")
        case .join(let join): String(localized: "\(day.name) added to \(join.day.name)")
        case .skip: String(localized: "\(day.name) skipped this week")
        }
    }
}
