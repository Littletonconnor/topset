import DesignSystem
import Foundation
import Store
import Training

/// The rack at the top of a cardio page: one thing for each workout, gold for one
/// that set a new best, and the number over it. All cardio has a shelf for each kind over the
/// last 4 weeks; a kind's own page has one for each of the last 3 months.
nonisolated struct CardioRack: Hashable, Sendable {
    nonisolated struct Shelf: Hashable, Sendable, Identifiable {
        /// "runs", or a month's first day.
        let id: String
        /// "Runs" or "December".
        let name: String
        let item: RackItem
        /// The oldest first; true for a new best.
        let workouts: [Bool]
        /// "5 h 10 min" or "35 mi"; nil when nothing measured it.
        let detail: String?
        /// The page it opens; nil for a month.
        let kind: CardioGroup?
    }

    /// "11", "99" or "0.87".
    let number: String
    /// "hours in 4 weeks", "mi in 3 months" or "mi today".
    let unit: String
    let shelves: [Shelf]
    /// "One for each workout. Gold had a new best."
    let caption: String

    /// Days the page of all cardio counts, back from today.
    private static let days = 28
    /// Shelves on it, those with the most time.
    static let mostShelves = 4
    private static let months = 3
    /// Minutes read well up to here, then hours.
    private static let hoursFrom = 36_000.0

    /// - Parameters:
    ///   - runs: everything on the page, newest first; nil without any.
    ///   - bests: the ids of those that set a new best.
    init?(
        _ runs: [RunSummary], kind: CardioGroup?, measure: CardioMeasure, bests: Set<RunSummary.ID>, now: Date
    ) {
        guard let latest = runs.first, let oldest = runs.last else { return nil }
        let today = LocalDate.string(for: now)
        // Up to today, or up to the last one for a lifter who has been away: never a zero.
        let start = kind == nil ? LocalDay.adding(1 - Self.days, to: today) : Self.firstMonth(to: today)
        let isLately = latest.localDate >= start
        let end = isLately ? today : latest.localDate
        let from =
            isLately ? start : kind == nil ? LocalDay.adding(1 - Self.days, to: end) : Self.firstMonth(to: end)
        let within = runs.filter { $0.localDate >= from }
        let scale = Scale(measure: measure, bests: bests)
        let months = kind.map { Self.byMonth(within, $0, max(from, oldest.localDate)...end, scale) }
        shelves = months ?? Self.byKind(within, scale)

        let total = within.map(measure.amount).reduce(0, +)
        let figure = scale.figure(total, of: within.count, kind)
        number = figure.number
        unit =
            if runs.count == 1 {
                Self.single(figure.unit, on: latest, today: today)
            } else if !isLately {
                String(localized: "\(figure.unit) up to \(RunningWords().dayOfYear(latest.startedAt, now: now))")
            } else if let months {
                months.count == 1
                    ? String(localized: "\(figure.unit) this month")
                    : String(localized: "\(figure.unit) in \(months.count) months")
            } else {
                String(localized: "\(figure.unit) in 4 weeks")
            }
        let hasGold = shelves.contains { $0.workouts.contains(true) }
        let one =
            kind.map { Self.one(RackItem(of: $0), for: $0.noun.one) } ?? String(localized: "One for each workout.")
        caption = hasGold ? String(localized: "\(one) Gold had a new best.") : one
    }

    /// How a rack counts and says what is on it.
    private struct Scale {
        let measure: CardioMeasure
        let bests: Set<RunSummary.ID>

        func detail(_ runs: [RunSummary]) -> String? {
            let amount = runs.map(measure.amount).reduce(0, +)
            return amount > 0 ? measure.text(amount) : nil
        }

        /// Oldest first, so the last one done stands at the end.
        func gold(_ runs: [RunSummary]) -> [Bool] { runs.reversed().map { bests.contains($0.id) } }

        /// How many there were where nothing was measured.
        func figure(_ amount: Double, of count: Int, _ kind: CardioGroup?) -> (number: String, unit: String) {
            guard amount > 0 else {
                let noun = kind?.noun ?? .workout
                return (count.formatted(), count == 1 ? noun.one : noun.many)
            }
            guard measure == .time, amount >= CardioRack.hoursFrom else { return measure.figure(amount) }
            return ((amount / 3600).formatted(.number.precision(.fractionLength(0))), String(localized: "hours"))
        }
    }

    // MARK: The shelves

    /// The kind with the most time first.
    private static func byKind(_ runs: [RunSummary], _ scale: Scale) -> [Shelf] {
        Dictionary(grouping: runs) { CardioGroup.of($0.exerciseID) }
            .map { kind, runs in (kind, runs, seconds: runs.compactMap(\.seconds).reduce(0, +)) }
            .sorted { ($0.seconds, $0.1.count, $1.0.title) > ($1.seconds, $1.1.count, $0.0.title) }
            .prefix(mostShelves)
            .map { kind, runs, _ in
                Shelf(
                    id: kind.title, name: kind.title, item: RackItem(of: kind), workouts: scale.gold(runs),
                    detail: scale.detail(runs), kind: kind)
            }
    }

    /// The oldest month first, from the first with any of them ever.
    private static func byMonth(
        _ runs: [RunSummary], _ kind: CardioGroup, _ days: ClosedRange<String>, _ scale: Scale
    ) -> [Shelf] {
        var months = [CardioBuckets.monthStart(days.lowerBound)]
        while let last = months.last, last < CardioBuckets.monthStart(days.upperBound) {
            months.append(CardioBuckets.adding(months: 1, to: last))
        }
        return months.map { month in
            let runs = runs.filter { CardioBuckets.monthStart($0.localDate) == month }
            return Shelf(
                id: month, name: (LocalDate.date(from: month) ?? .now).formatted(.dateTime.month(.wide)),
                item: RackItem(of: kind), workouts: scale.gold(runs), detail: scale.detail(runs), kind: nil)
        }
    }

    private static func firstMonth(to day: String) -> String {
        CardioBuckets.adding(months: 1 - months, to: CardioBuckets.monthStart(day))
    }

    // MARK: The words

    /// "mi today" or "min on Dec 17", for the only one so far.
    private static func single(_ unit: String, on run: RunSummary, today: String) -> String {
        if run.localDate >= today { return String(localized: "\(unit) today") }
        return String(localized: "\(unit) on \(run.startedAt.formatted(.dateTime.month(.abbreviated).day()))")
    }

    private static func one(_ item: RackItem, for noun: String) -> String {
        switch item {
        case .shoe: String(localized: "A shoe for each \(noun).")
        case .boot: String(localized: "A boot for each \(noun).")
        case .wheel: String(localized: "A wheel for each \(noun).")
        case .goggles, .stopwatch, .kettlebell, .plate: String(localized: "One for each \(noun).")
        }
    }
}

nonisolated extension RackItem {
    init(of kind: CardioGroup) {
        switch kind {
        case .runs: self = .shoe
        case .walks: self = .boot
        case .rides: self = .wheel
        case .only(let exerciseID):
            let isSwim = CardioKind(exerciseID: exerciseID, tracking: .distanceTime) == .swimming
            self = isSwim ? .goggles : .stopwatch
        }
    }
}
