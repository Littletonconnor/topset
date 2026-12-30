import DesignSystem
import Foundation
import Store
import Training

/// The rack at the top of the page of all cardio: a shelf for each kind over the last 4 weeks, one thing on it for
/// each workout, gold for one that set a new best, and the number over it.
nonisolated struct CardioRack: Hashable, Sendable {
    nonisolated struct Shelf: Hashable, Sendable, Identifiable {
        let id: String
        /// "Runs".
        let name: String
        let item: RackItem
        /// The oldest first; true for a new best.
        let workouts: [Bool]
        /// "5 h 10 min"; nil when nothing measured it.
        let detail: String?
        /// The page it opens.
        let kind: CardioGroup
    }

    /// "11" or "99".
    let number: String
    /// "hours in 4 weeks" or "min on Dec 17".
    let unit: String
    let shelves: [Shelf]
    /// "One for each workout. Gold had a new best."
    let caption: String

    /// Days it counts, back from today.
    private static let days = 28
    /// The shelves it has room for, those with the most time.
    static let mostShelves = 4

    /// - Parameters:
    ///   - runs: every piece of cardio, newest first; nil without any.
    ///   - bests: the ids of those that set a new best.
    init?(_ runs: [RunSummary], measure: CardioMeasure, bests: Set<RunSummary.ID>, now: Date) {
        guard let latest = runs.first else { return nil }
        let today = LocalDate.string(for: now)
        let start = LocalDay.adding(1 - Self.days, to: today)
        // Up to today, or up to the last one for a lifter who has been away: never a zero.
        let isLately = latest.localDate >= start
        let from = isLately ? start : LocalDay.adding(1 - Self.days, to: latest.localDate)
        let within = runs.filter { $0.localDate >= from }
        shelves = Self.byKind(within, measure: measure, bests: bests)

        let figure = measure.total(within, noun: .workout)
        number = figure.number
        unit =
            if runs.count == 1 {
                CardioMonth.single(figure.unit, on: latest, today: today)
            } else if !isLately {
                String(localized: "\(figure.unit) up to \(RunningWords().dayOfYear(latest.startedAt, now: now))")
            } else {
                String(localized: "\(figure.unit) in 4 weeks")
            }
        let one = String(localized: "One for each workout.")
        caption =
            shelves.contains { $0.workouts.contains(true) } ? String(localized: "\(one) Gold had a new best.") : one
    }

    /// The kind with the most time first.
    private static func byKind(
        _ runs: [RunSummary], measure: CardioMeasure, bests: Set<RunSummary.ID>
    ) -> [Shelf] {
        Dictionary(grouping: runs) { CardioGroup.of($0.exerciseID) }
            .map { kind, runs in (kind, runs, seconds: runs.compactMap(\.seconds).reduce(0, +)) }
            .sorted { ($0.seconds, $0.1.count, $1.0.title) > ($1.seconds, $1.1.count, $0.0.title) }
            .prefix(mostShelves)
            .map { kind, runs, _ in
                let amount = runs.map(measure.amount).reduce(0, +)
                return Shelf(
                    id: kind.title, name: kind.title, item: RackItem(of: kind),
                    workouts: runs.reversed().map { bests.contains($0.id) },
                    detail: amount > 0 ? measure.text(amount) : nil, kind: kind)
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
