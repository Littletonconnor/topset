import Foundation
import Store
import Training

/// What a lift's chart draws, worked out once for a range: a dot for every
/// workout at the heaviest weight lifted that day (or the longest hold), where the weight is now and
/// how far it moved, and how often the lift was done. Plain values, so every
/// state from one workout to years is tested without a screen.
nonisolated struct LiftDots: Hashable, Sendable {
    /// One workout.
    nonisolated struct Dot: Hashable, Sendable, Identifiable {
        let id: String
        let date: Date
        /// In the lifter's unit, or reps.
        let value: Double
        /// "8, 8, 7 reps", the sets at `value`, shown under it while the dot is touched; empty for a friend
        /// whose weights are yet to show. The day's other weights are on its own row in every workout.
        let sets: String
        /// Far lighter than the workouts around it, such as warm-ups alone: a faint dot off the line.
        let isLight: Bool
    }

    /// How the weight moved over the range.
    nonisolated enum Change: Hashable, Sendable {
        /// "60 lb", "since Jan 5"; green with an arrow.
        case better(String, since: String)
        case note(String)
    }

    /// Days at one weight before it reads as the same, not as the gain that led there.
    static let stuckDays = 21.0

    let measure: LiftMeasure
    /// Oldest first.
    let dots: [Dot]
    /// The dots the line runs through: every one that isn't light.
    let line: [Dot]
    /// The first and last dot's dates; nil with no dots.
    let dates: ClosedRange<Date>?
    /// The best of the last three workouts; nil with none in the range.
    let now: Double?
    let change: Change
    let frequency: LiftFrequency

    /// - Parameters:
    ///   - history: every workout with the lift.
    ///   - start: the range's first day.
    ///   - bodyweight: a lift done with body weight, whose weight is what was added.
    ///   - columns: a hold's, carry's or sprint's own columns, which its sets read in.
    init(
        _ history: ExerciseHistory, since start: Date, bodyweight: Bool = false, columns: SetColumns? = nil,
        now today: Date = .now
    ) {
        let measure = LiftMeasure(history, bodyweight: bodyweight)
        let light = history.lightIDs
        let all = history.sessions.reversed().compactMap { session in
            measure.value(session, best: history.best).map { value in
                let sets = SetLine(session.sets, columns: columns)
                return Dot(
                    id: session.id, date: session.date, value: value,
                    sets: history.best == nil ? Self.reps(sets, at: value, measure) : sets.text,
                    isLight: light.contains(session.id))
            }
        }
        self.init(
            measure, all, since: start, frequency: LiftFrequency(history, since: start, now: today))
    }

    /// Dots worked out beforehand, oldest first; the ones from before `start` only say there is more to see.
    init(_ measure: LiftMeasure, _ all: [Dot], since start: Date, frequency: LiftFrequency) {
        let dots = all.filter { $0.date >= start }
        self.measure = measure
        self.dots = dots
        let steady = dots.filter { !$0.isLight }
        let line = steady.isEmpty ? dots : steady
        self.line = line
        dates = dots.first.flatMap { first in dots.last.map { first.date...max($0.date, first.date) } }
        let current = Self.current(line, measure)
        now = current
        change =
            current.map { Self.change(line, now: $0, measure) } ?? .note(all.isEmpty ? Self.startNote : Self.emptyNote)
        self.frequency = frequency
    }

    static var startNote: String { String(localized: "Your first working set starts the chart.") }
    static var emptyNote: String { String(localized: "Pick a longer range to see your workouts.") }

    /// "8, 8, 7 reps", every set done at the weight the dot stands for, or every set where the dot is reps.
    private static func reps(_ sets: SetLine, at value: Double, _ measure: LiftMeasure) -> String {
        let shown = measure == .reps ? sets.groups : sets.groups.filter { $0.weight == value }
        let figures = shown.map(\.figures).joined(separator: ", ")
        return figures == "1" ? String(localized: "1 rep") : String(localized: "\(figures) reps")
    }

    /// The workout `now` was read from, the latest at that weight, so the dot that
    /// stands out is the number the page shows.
    var mark: Dot? { line.last { $0.value == now } }

    /// A friend's workout in words: "First" on the one the rest count from, and "Stronger", "Same" or
    /// "Lower" against it for any other.
    func gainText(_ dot: Dot) -> String {
        dot.id == line.first?.id ? String(localized: "First") : LiftMeasure.strengthText(dot.value)
    }
}

nonisolated extension LiftDots {
    /// The workout closest to a date, by binary search over the sorted dots.
    func nearest(_ date: Date) -> Dot? {
        var low = 0
        var high = dots.count
        while low < high {
            let mid = (low + high) / 2
            if dots[mid].date < date { low = mid + 1 } else { high = mid }
        }
        guard low > 0 else { return dots.first }
        guard low < dots.count else { return dots.last }
        let before = dots[low - 1]
        return date.timeIntervalSince(before.date) <= dots[low].date.timeIntervalSince(date) ? before : dots[low]
    }

    /// Builds the chart off the main actor.
    @concurrent
    static func make(
        _ history: ExerciseHistory, since start: Date, bodyweight: Bool, columns: SetColumns? = nil
    ) async -> LiftDots {
        LiftDots(history, since: start, bodyweight: bodyweight, columns: columns)
    }
}
