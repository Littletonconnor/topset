import Contracts
import Foundation
import Training

/// The lifter's own number of sets in words, for the week's page, its own, the
/// program's notice and the sheet that changes a muscle's sets.
public enum OwnSetsText {
    /// "Your chest grows best on 12 sets", or "Your back doesn’t need more sets".
    public static func title(_ find: OwnSetsFind) -> String {
        let muscle = muscle(find.group)
        switch (find.verdict, isPlural(find.group)) {
        case (.best, false): return String(localized: "Your \(muscle) grows best on \(find.best.sets) sets")
        case (.best, true): return String(localized: "Your \(muscle) grow best on \(find.best.sets) sets")
        case (.enough, false): return String(localized: "Your \(muscle) doesn’t need more sets")
        case (.enough, true): return String(localized: "Your \(muscle) don’t need more sets")
        }
    }

    /// "You’re on 16 a week now", or "10 a week did as much as 14".
    public static func detail(_ find: OwnSetsFind) -> String {
        let now = HouseText.sets(find.planned)
        return find.verdict == .best
            ? String(localized: "You’re on \(now) a week now")
            : String(localized: "\(find.best.sets) a week did as much as \(now)")
    }

    /// The page's big line, under `owner`: "12 sets a week works best".
    public static func headline(_ find: OwnSetsFind) -> String {
        find.verdict == .best
            ? String(localized: "\(CoachText.sets(find.best.sets)) a week works best")
            : String(localized: "\(CoachText.sets(find.best.sets)) a week is enough")
    }

    /// "Your chest".
    public static func owner(_ find: OwnSetsFind) -> String { String(localized: "Your \(muscle(find.group))") }

    /// "Chest", the page's small title once it scrolls.
    public static func subject(_ find: OwnSetsFind) -> String { PlanReview.name(find.group) }

    /// What the stacks count.
    public static func proof(_ find: OwnSetsFind) -> String {
        String(
            localized:
                "What \(Catalog.name(find.own.exerciseID)) gained on each number of \(muscle(find.group)) sets.")
    }

    /// Fewer minutes a week than this either way is the same time.
    static let sameMinutes = 5

    /// What going back does.
    public static func lead(_ find: OwnSetsFind) -> String {
        let fewer = HouseText.sets(find.planned - Double(find.best.sets))
        if find.verdict == .enough {
            return String(
                localized: "About the same gain on \(fewer) fewer sets a week. Put the time into something else.")
        }
        guard abs(find.minutes) >= sameMinutes else {
            return String(localized: "Your workouts take about the same time.")
        }
        return find.minutes > 0
            ? String(localized: "Going back to \(find.best.sets) saves you about \(minutes(find)) a week.")
            : String(localized: "Going back to \(find.best.sets) adds about \(minutes(find)) a week.")
    }

    /// "13 minutes", more or fewer.
    static func minutes(_ find: OwnSetsFind) -> String {
        let count = abs(find.minutes)
        return count == 1 ? String(localized: "1 minute") : String(localized: "\(count) minutes")
    }

    public static func button(_ find: OwnSetsFind) -> String { String(localized: "Go back to \(find.best.sets)") }

    /// "+6 lb", or "−2 lb" for a lift that went down.
    public static func gain(_ stretch: OwnSets.Stretch, unit: WeightUnit = .current) -> String {
        let size = unit.fromPounds(abs(stretch.lbMonth))
        // Half a kilo a month is worth seeing; half a pound isn't.
        let shown = unit == .pounds ? size.rounded() : (size * 2).rounded() / 2
        let sign = shown == 0 ? "" : stretch.lbMonth > 0 ? "+" : "−"
        return "\(sign)\(HouseText.sets(shown)) \(unit.symbol)"
    }

    /// "Sep – Oct", or "Nov" for weeks inside one month.
    public static func when(_ stretch: OwnSets.Stretch) -> String {
        let months = [stretch.from, stretch.to].compactMap { LocalDate.date(from: $0) }
            .map { $0.formatted(.dateTime.month(.abbreviated)) }
        guard let first = months.first, let last = months.last, first != last else { return months.first ?? "" }
        return "\(first) – \(last)"
    }

    /// After the change, on the program: "12 chest sets a week", and why.
    public static func done(_ taken: OwnSetsMemory.Taken) -> (title: String, detail: String) {
        let why =
            switch taken.verdict {
            case .best: String(localized: "Your best number, from next week")
            case .enough: String(localized: "Enough for the same gain, from next week")
            case nil: String(localized: "From next week")
            }
        return (String(localized: "\(taken.sets) \(muscle(taken.group)) sets a week"), why)
    }

    /// On the sheet that changes a muscle's sets, what the log says about one number: the number
    /// to go back to, then the one the program is on.
    public static func note(on sets: Double, planned: Double, own: OwnSets, band: Bounds) -> String? {
        if let answer = own.answer(planned: planned, band: band), Double(answer.stretch.sets) == sets {
            let gain = gain(answer.stretch)
            return answer.verdict == .best
                ? String(localized: "Your best: \(gain) a month") : String(localized: "Just as good: \(gain) a month")
        }
        guard sets == planned, let now = own.stretch(near: planned) else { return nil }
        return String(localized: "Now: \(gain(now)) a month")
    }

    private static func muscle(_ group: MuscleGroup) -> String { PlanReview.name(group).lowercased() }

    /// "Quads grow", "chest grows".
    private static func isPlural(_ group: MuscleGroup) -> Bool { group.rawValue.hasSuffix("s") }
}
