import Foundation
import Training

/// What Topset says about a lifter's first month, on Today and on its page.
public enum FirstMonthText {
    public static var title: String { String(localized: "Your first month") }

    /// "Up 20 lb", or "8 workouts done" when nothing moved yet.
    public static func headline(_ month: FirstMonth) -> String {
        guard let best = month.best else { return done(month) }
        switch best.change {
        case .weight(let pounds) where best.isAssisted: return String(localized: "\(gapLabel(pounds)) less help")
        case .weight(let pounds): return String(localized: "Up \(gapLabel(pounds))")
        case .reps(let reps): return String(localized: "Up \(count(reps))")
        case .same, .down: return done(month)
        }
    }

    private static func done(_ month: FirstMonth) -> String {
        month.workouts == 1
            ? String(localized: "1 workout done") : String(localized: "\(month.workouts) workouts done")
    }

    /// "Machine Chest Press, 10 reps both times", or the days it covers when nothing moved yet.
    public static func detail(_ month: FirstMonth, today: String) -> String {
        guard let best = month.best else { return days(month, today: today) }
        let name = Catalog.name(best.id)
        if case .reps = best.change {
            return best.from.loadLb > 0
                ? String(localized: "\(name), \(loadLabel(best.from.loadLb)) both times")
                : String(localized: "\(name), at your own weight")
        }
        return best.from.reps == best.now.reps
            ? String(localized: "\(name), \(count(best.now.reps)) both times")
            : String(localized: "\(name), \(count(best.from.reps)) then, \(best.now.reps) now")
    }

    /// "60 lb", or "8 reps" for a lift that went up in reps, over each stack.
    public static func figure(_ mark: FirstMonth.Mark, of lift: FirstMonth.Lift) -> String {
        if case .weight = lift.change { return loadLabel(mark.loadLb) }
        return count(mark.reps)
    }

    /// "20 lb" up "from 80" to "100 lb", for a lift's row. One that didn't go up has no gain, and says its sets.
    public static func row(_ lift: FirstMonth.Lift) -> (gained: String?, detail: String, now: String?) {
        let (from, now) = (lift.from, lift.now)
        switch lift.change {
        case .weight(let pounds):
            let isSame = from.reps == now.reps
            return (
                lift.isAssisted ? String(localized: "\(gapLabel(pounds)) less help") : gapLabel(pounds),
                String(localized: "from \(isSame ? loadText(from.loadLb) : set(from))"),
                isSame ? loadLabel(now.loadLb) : set(now)
            )
        case .reps(let reps):
            return (count(reps), String(localized: "from \(from.loadLb > 0 ? set(from) : "\(from.reps)")"), set(now))
        case .same: return (nil, String(localized: "\(set(now)) both times"), nil)
        case .down: return (nil, String(localized: "\(set(from)) → \(set(now))"), nil)
        }
    }

    /// "60 × 10", or "12 reps" without a weight.
    public static func set(_ mark: FirstMonth.Mark) -> String {
        mark.loadLb > 0 ? "\(loadText(mark.loadLb)) × \(mark.reps)" : count(mark.reps)
    }

    /// "Day 1", or "Dec 4" for a lift that started or found its weight later.
    public static func start(_ lift: FirstMonth.Lift, in month: FirstMonth) -> String {
        lift.since == month.span.from ? String(localized: "Day 1") : day(lift.since)
    }

    /// "Now" while it is news, then the day the month ended.
    public static func end(_ month: FirstMonth, today: String) -> String {
        month.span.isOffered(on: today) ? String(localized: "Now") : day(month.span.through)
    }

    /// "Since November 30", and once it is history "Nov 30 to Dec 27".
    private static func days(_ month: FirstMonth, today: String) -> String {
        guard month.span.isOffered(on: today) else {
            return String(localized: "\(day(month.span.from)) to \(day(month.span.through))")
        }
        let since = LocalDate.date(from: month.span.from)?.formatted(.dateTime.month(.wide).day()) ?? ""
        return String(localized: "Since \(since)")
    }

    private static func count(_ reps: Int) -> String {
        reps == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps")
    }

    private static func day(_ localDate: String) -> String {
        LocalDate.date(from: localDate)?.formatted(.dateTime.month(.abbreviated).day()) ?? localDate
    }
}
