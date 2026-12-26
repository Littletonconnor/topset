import Contracts
import Foundation
import Training

/// The words for a leg day too close to a run: its row on Today, the choices
/// on its sheet and the toast after each.
public enum LegsText {
    /// "Swap Monday and Tuesday?", "Move Lower A to Wednesday?", "Do Upper A first?", "Fewer leg sets today?".
    public static func title(_ legs: LegsAfterRun) -> String {
        switch legs.best {
        case .move(let to, let other), .everyWeek(let to, let other):
            guard other != nil else {
                return String(localized: "Move \(legs.day.name) to \(MissedText.dayName(to, today: legs.today))?")
            }
            let (first, second) = pair(legs, to)
            return String(localized: "Swap \(first) and \(second)?")
        case .first(let day): return String(localized: "Do \(day.name) first?")
        case .fewerSets:
            return legs.date == legs.today
                ? String(localized: "Fewer leg sets today?") : String(localized: "Fewer leg sets tomorrow?")
        }
    }

    /// "Rests your legs after 9 mi", "Rests your legs for Sunday’s long run", "2 a lift, after 9 mi Sunday".
    public static func detail(_ legs: LegsAfterRun) -> String {
        switch legs.cause {
        case .usual(let date): return String(localized: "Rests your legs for \(weekday(date))’s long run")
        case .ran(let date, let metres, let exerciseID, let isLong):
            let run = distance(metres, exerciseID: exerciseID, isLong: isLong)
            guard legs.best == .fewerSets else { return String(localized: "Rests your legs after \(run)") }
            return String(
                localized: "\(LegsAfterRun.sets) a lift, after \(run) \(MissedText.dayName(date, today: legs.today))")
        }
    }

    /// The sheet's title.
    public static func heading(_ legs: LegsAfterRun) -> String {
        legs.cause.isRun ? String(localized: "Legs after your run") : String(localized: "Legs before your run")
    }

    /// The pill, and the sheet's button: one word.
    public static func button(_ fix: LegsAfterRun.Fix) -> String {
        switch fix {
        case .move(_, let other), .everyWeek(_, let other):
            other == nil ? String(localized: "Move") : String(localized: "Swap")
        case .first: String(localized: "Start")
        case .fewerSets: String(localized: "Change")
        }
    }

    /// "Swap this week", "Swap every week", "Keep Monday, fewer leg sets".
    public static func choice(_ fix: LegsAfterRun.Fix, of legs: LegsAfterRun) -> String {
        switch fix {
        case .move(let to, nil): String(localized: "Move it to \(MissedText.dayName(to, today: legs.today))")
        case .move: String(localized: "Swap this week")
        case .everyWeek(let to, nil): String(localized: "Move it to \(weekday(to)) every week")
        case .everyWeek: String(localized: "Swap every week")
        case .first(let day): String(localized: "\(day.name) first")
        case .fewerSets:
            // On any days the workout has no weekday to keep.
            legs.pegs.isEmpty
                ? String(localized: "Keep \(legs.day.name), fewer leg sets")
                : String(localized: "Keep \(weekday(legs.date)), fewer leg sets")
        }
    }

    /// Why to pick it, in one line.
    public static func why(_ fix: LegsAfterRun.Fix, of legs: LegsAfterRun) -> String {
        switch fix {
        case .move: String(localized: "Your legs get \(weekday(legs.date)) off")
        case .everyWeek:
            String(localized: "You ran long on \(legs.longRuns) of your last 4 \(weekday(legs.cause.date))s")
        case .first: String(localized: "\(legs.day.name) comes next, on fresher legs")
        case .fewerSets: String(localized: "\(LegsAfterRun.sets) sets of each leg lift, same weights")
        }
    }

    /// The toast: "Monday and Tuesday swapped", "Lower A moved to Wednesday", "Fewer leg sets on Monday".
    public static func done(_ fix: LegsAfterRun.Fix, of legs: LegsAfterRun) -> String {
        switch fix {
        case .move(let to, nil): return String(localized: "\(legs.day.name) moved to \(weekday(to))")
        case .everyWeek(let to, nil): return String(localized: "\(legs.day.name) moved to \(weekday(to)) every week")
        case .move(let to, _):
            let (first, second) = pair(legs, to)
            return String(localized: "\(first) and \(second) swapped")
        case .everyWeek(let to, _):
            let (first, second) = pair(legs, to)
            return String(localized: "\(first) and \(second) swapped every week")
        case .first(let day): return String(localized: "\(day.name) first")
        case .fewerSets: return String(localized: "Fewer leg sets in \(legs.day.name)")
        }
    }

    /// The two days, the earlier one first.
    private static func pair(_ legs: LegsAfterRun, _ to: Date) -> (String, String) {
        (weekday(min(legs.date, to)), weekday(max(legs.date, to)))
    }

    private static func weekday(_ date: Date) -> String { date.formatted(.dateTime.weekday(.wide)) }

    /// "9 mi", "a hard 4.5 mi".
    private static func distance(_ metres: Double, exerciseID: String, isLong: Bool) -> String {
        let scale = RunFigure.scale(of: exerciseID)
        let value = scale.value(ofMetres: metres).formatted(.number.precision(.fractionLength(0...1)))
        let run = "\(value) \(scale.symbol().rawValue)"
        return isLong ? run : String(localized: "a hard \(run)")
    }
}
