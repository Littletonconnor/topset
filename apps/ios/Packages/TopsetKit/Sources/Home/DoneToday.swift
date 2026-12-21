import Foundation
import Store
import Training

/// What today's finished training came to, for Today's card once the day is
/// done: how long, how many working sets, and the lift that set a new best.
/// Worked out when Home rebuilds, never in `body`.
struct DoneToday: Equatable {
    /// Today's date, "2026-12-21", which opens the day's lifts.
    let key: String
    let date: Date
    let durationSeconds: Int
    let sets: Int
    /// The name of the lift whose best was set today; the newest if several.
    let best: String?
    /// How many lifts set a best today.
    let bests: Int

    /// Today's finished workouts and the bests set today, or nil before the
    /// first workout today ends.
    static func from(_ workouts: [Workout], stats: [ExerciseStats], now: Date) -> DoneToday? {
        let key = LocalDate.string(for: now)
        let today = workouts.filter { $0.localDate == key && $0.status == .completed }
        guard let first = today.min(by: { $0.startedAt < $1.startedAt }) else { return nil }
        let figures = today.map(WorkoutQuery.figures(of:))
        let set = stats.filter { $0.bestAt.map { LocalDate.string(for: $0) == key } ?? false }
        let newest = set.max { ($0.bestAt ?? .distantPast) < ($1.bestAt ?? .distantPast) }
        return DoneToday(
            key: key, date: first.startedAt,
            durationSeconds: figures.map(\.durationSeconds).reduce(0, +),
            sets: figures.map(\.workingSets).reduce(0, +),
            best: newest?.name, bests: set.count)
    }

    /// "New best" over one lift's name, "New bests" over "Bench +1".
    var bestTitle: String { bests > 1 ? String(localized: "New bests") : String(localized: "New best") }

    var bestValue: String? {
        guard let best else { return nil }
        return bests > 1 ? "\(best) +\(bests - 1)" : best
    }
}
