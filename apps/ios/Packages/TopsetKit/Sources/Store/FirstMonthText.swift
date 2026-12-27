import Foundation
import Training

/// What Topset says about a lifter's first month, on Today and on its page.
public enum FirstMonthText {
    public static var title: String { String(localized: "Your first month") }

    /// "Machine Chest Press is up 20 lb", or "8 workouts done" when nothing moved yet.
    public static func headline(_ month: FirstMonth) -> String {
        guard let best = month.best else { return done(month) }
        let name = Catalog.name(best.id)
        switch best.change {
        case .weight(let pounds) where best.isAssisted:
            return String(localized: "\(name) needs \(loadLabel(pounds)) less help")
        case .weight(let pounds): return String(localized: "\(name) is up \(loadLabel(pounds))")
        case .reps(let reps): return String(localized: "\(name) is up \(count(reps))")
        case .same, .down: return done(month)
        }
    }

    private static func done(_ month: FirstMonth) -> String { String(localized: "\(workouts(month)) done") }

    private static func workouts(_ month: FirstMonth) -> String {
        month.workouts == 1 ? String(localized: "1 workout") : String(localized: "\(month.workouts) workouts")
    }

    /// "10 reps both times.", under the headline.
    public static func subhead(_ lift: FirstMonth.Lift) -> String {
        if case .reps = lift.change {
            return lift.from.loadLb > 0
                ? String(localized: "\(loadLabel(lift.from.loadLb)) both times.")
                : String(localized: "At your own weight both times.")
        }
        return lift.from.reps == lift.now.reps
            ? String(localized: "\(count(lift.now.reps)) both times.")
            : String(localized: "\(count(lift.from.reps)) then, \(lift.now.reps) now.")
    }

    /// "60 lb", or "8 reps" for a lift that went up in reps, over each stack.
    public static func figure(_ mark: FirstMonth.Mark, of lift: FirstMonth.Lift) -> String {
        if case .weight = lift.change { return loadLabel(mark.loadLb) }
        return count(mark.reps)
    }

    /// "80 → 100 lb", "60 lb: 8 → 11 reps" or "55 × 12 both times", under a lift's name.
    public static func detail(_ lift: FirstMonth.Lift) -> String {
        let (from, now) = (lift.from, lift.now)
        switch lift.change {
        case .weight where lift.isAssisted:
            return String(localized: "\(loadText(from.loadLb)) → \(loadLabel(now.loadLb)) of help")
        case .weight where from.reps == now.reps:
            return String(localized: "\(loadText(from.loadLb)) → \(loadLabel(now.loadLb))")
        case .weight, .down: return String(localized: "\(set(from)) → \(set(now))")
        case .reps:
            let reps = String(localized: "\(from.reps) → \(count(now.reps))")
            return from.loadLb > 0 ? String(localized: "\(loadLabel(from.loadLb)): \(reps)") : reps
        case .same: return String(localized: "\(set(now)) both times")
        }
    }

    /// "+20 lb", "+3 reps" or "Same", at the end of its row; nil for a lift that slipped.
    public static func gain(_ lift: FirstMonth.Lift) -> String? {
        switch lift.change {
        case .weight(let pounds): lift.isAssisted ? "\u{2212}\(loadLabel(pounds))" : "+\(loadLabel(pounds))"
        case .reps(let reps): "+\(count(reps))"
        case .same: String(localized: "Same")
        case .down: nil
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

    /// "12 workouts since November 30", and once it is history "12 workouts, Nov 30 to Dec 27".
    public static func subtitle(_ month: FirstMonth, today: String) -> String {
        guard month.span.isOffered(on: today) else {
            return String(
                localized: "\(workouts(month)), \(day(month.span.from)) to \(day(month.span.through))")
        }
        let since = LocalDate.date(from: month.span.from)?.formatted(.dateTime.month(.wide).day()) ?? ""
        return String(localized: "\(workouts(month)) since \(since)")
    }

    private static func count(_ reps: Int) -> String {
        reps == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps")
    }

    private static func day(_ localDate: String) -> String {
        LocalDate.date(from: localDate)?.formatted(.dateTime.month(.abbreviated).day()) ?? localDate
    }
}
