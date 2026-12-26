import Foundation
import Store
import Training

/// What a lift's chart draws, worked out once for a range: a dot for every
/// workout at the heaviest weight lifted that day (or the longest hold), where the weight is now and
/// how far it moved, and how often the lift was done. Plain values, so every
/// state from one workout to years is tested without a screen.
nonisolated struct LiftDots: Hashable, Sendable {
    /// What a dot's height is.
    nonisolated enum Measure: Hashable, Sendable {
        case weight
        /// Weight hung on a bodyweight lift.
        case added
        /// Help taken off body weight: less of it is progress.
        case help
        /// Most reps in a set, where no weight is logged.
        case reps
        /// Percent the est. max moved from the range's first workout, for a friend who keeps weights private.
        /// It only places the dot: the page says it in words.
        case gain
        /// Seconds, for the day's longest hold.
        case hold
        /// The day's farthest piece, for a sprint or a sled, in the unit it is read in.
        case far(DistanceUnit)

        /// Progress goes down.
        var lessIsBetter: Bool { self == .help }

        var title: String {
            switch self {
            case .weight: String(localized: "Weight")
            case .added: String(localized: "Added weight")
            case .help: String(localized: "Help")
            case .reps: String(localized: "Most reps")
            case .gain: String(localized: "Strength")
            case .hold: MeasureBest.longestHold.title
            case .far: MeasureBest.farthest.title
            }
        }

        /// "lb", "kg", "reps" or "rep"; nil for a friend's strength, which is in words, and a time.
        func unit(_ value: Double) -> String? {
            switch self {
            case .weight, .added, .help: WeightUnit.current.symbol
            case .reps: value == 1 ? String(localized: "rep") : String(localized: "reps")
            case .far(let scale): scale.symbol().rawValue
            case .gain, .hold: nil
            }
        }

        /// "215", "Stronger" or "1:05".
        func number(_ value: Double) -> String {
            switch self {
            case .weight, .added, .help, .reps, .far: decimalText(value)
            case .gain: LiftDots.strengthText(value)
            case .hold: timeText(value)
            }
        }
    }

    /// One workout.
    nonisolated struct Dot: Hashable, Sendable, Identifiable {
        let id: String
        let date: Date
        /// In the lifter's unit, or reps.
        let value: Double
        /// "215 lb × 8, 8, 7", shown while the dot is touched.
        let sets: String
        /// "8, 8, 7 reps" for a day at one weight, which the number over the chart already says.
        var reps: String?
        /// Far lighter than the workouts around it, such as warm-ups alone: a faint dot off the line.
        let isLight: Bool
    }

    /// How the weight moved over the range.
    nonisolated enum Change: Hashable, Sendable {
        /// "60 lb", "since Jan 5"; green with an arrow.
        case better(String, since: String)
        case note(String)
    }

    /// Workouts the weight is read from, so one lighter day never looks like lost strength.
    static let recent = 3
    /// Days at one weight before it reads as the same, not as the gain that led there.
    static let stuckDays = 21.0

    let measure: Measure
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
        let measure = Self.measure(history, bodyweight: bodyweight)
        let light = history.lightIDs
        let all = history.sessions.reversed().compactMap { session in
            Self.value(session, measure, best: history.best).map { value in
                let sets = SetLine(session.sets, columns: columns)
                return Dot(
                    id: session.id, date: session.date, value: value, sets: sets.text,
                    reps: history.best == nil ? Self.reps(sets) : nil,
                    isLight: light.contains(session.id))
            }
        }
        self.init(
            measure, all, since: start, frequency: LiftFrequency(history, since: start, now: today))
    }

    /// Dots worked out beforehand, oldest first; the ones from before `start` only say there is more to see.
    init(_ measure: Measure, _ all: [Dot], since start: Date, frequency: LiftFrequency) {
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

    /// Weight when the latest full workout carried some, else reps; a hold's, carry's or sprint's own best.
    private static func measure(_ history: ExerciseHistory, bodyweight: Bool) -> Measure {
        switch history.best {
        case .longestHold: return .hold
        case .heaviestCarry: return .weight
        case .farthest: return .far(history.scale)
        case nil: break
        }
        if history.isAssisted { return .help }
        let light = history.lightIDs
        let latest = history.sessions.first { session in
            !light.contains(session.id) && session.sets.contains { $0.type.isWork && ($0.reps ?? 0) > 0 }
        }
        let loaded = latest?.sets.contains { $0.type.isWork && ($0.loadLb ?? 0) > 0 } ?? false
        guard loaded else { return .reps }
        return bodyweight ? .added : .weight
    }

    /// The day's heaviest working weight, least help, most reps or longest hold; nil when the day logged none.
    private static func value(_ session: ExerciseHistory.Session, _ measure: Measure, best: MeasureBest?) -> Double? {
        if best != nil {
            return session.measure.map { value in
                switch measure {
                case .weight: shown(value)
                case .far(let scale): scale.value(ofMetres: value)
                default: value
                }
            }
        }
        let work = session.sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }
        guard !work.isEmpty else { return nil }
        switch measure {
        case .weight: return work.compactMap(\.loadLb).max().flatMap { $0 > 0 ? shown($0) : nil }
        case .added: return shown(work.map { $0.loadLb ?? 0 }.max() ?? 0)
        case .help: return shown(work.map { $0.loadLb ?? 0 }.min() ?? 0)
        case .reps: return work.compactMap(\.reps).max().map(Double.init)
        case .gain, .hold, .far: return nil
        }
    }

    /// "8, 8, 7 reps"; nil for a day at more than one weight.
    private static func reps(_ sets: SetLine) -> String? {
        guard sets.groups.count == 1, let figures = sets.groups.first?.figures else { return nil }
        return figures == "1" ? String(localized: "1 rep") : String(localized: "\(figures) reps")
    }

    /// The workout `now` was read from, the latest at that weight, so the dot that
    /// stands out is the number the page shows.
    var mark: Dot? { line.last { $0.value == now } }

    /// A friend's workout in words: "First" on the one the rest count from, and "Stronger", "Same" or
    /// "Lower" against it for any other.
    func gainText(_ dot: Dot) -> String {
        dot.id == line.first?.id ? String(localized: "First") : Self.strengthText(dot.value)
    }

    /// "Stronger", "Same" or "Lower" for how far an est. max moved.
    static func strengthText(_ moved: Double) -> String {
        if moved == 0 { return String(localized: "Same") }
        return moved > 0 ? String(localized: "Stronger") : String(localized: "Lower")
    }

    private static func shown(_ pounds: Double) -> Double {
        // As the app writes the weight, so 80 kg entered in pounds isn't 79.83.
        Double(loadText(pounds)) ?? WeightUnit.current.fromPounds(pounds)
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
