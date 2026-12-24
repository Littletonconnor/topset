import Foundation
import Store
import Training

/// What a lift's chart draws, worked out once for a range: a dot for every
/// workout at the heaviest weight lifted that day, where the weight is now and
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

        var title: String {
            switch self {
            case .weight: String(localized: "Weight")
            case .added: String(localized: "Added weight")
            case .help: String(localized: "Help")
            case .reps: String(localized: "Most reps")
            }
        }

        /// "lb", "kg", "reps" or "rep".
        func unit(_ value: Double) -> String {
            guard self == .reps else { return WeightUnit.current.symbol }
            return value == 1 ? String(localized: "rep") : String(localized: "reps")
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
    /// The best of the last three workouts; nil with none in the range.
    let now: Double?
    let change: Change
    let frequency: LiftFrequency

    /// - Parameters:
    ///   - history: every workout with the lift.
    ///   - start: the range's first day.
    ///   - bodyweight: a lift done with body weight, whose weight is what was added.
    init(_ history: ExerciseHistory, since start: Date, bodyweight: Bool = false, now today: Date = .now) {
        let measure = Self.measure(history, bodyweight: bodyweight)
        let light = history.lightIDs
        let all = history.sessions.reversed().compactMap { session in
            Self.value(session.sets, measure).map { value in
                Dot(
                    id: session.id, date: session.date, value: value, sets: SetLine(session.sets).text,
                    isLight: light.contains(session.id))
            }
        }
        let dots = all.filter { $0.date >= start }
        self.measure = measure
        self.dots = dots
        let steady = dots.filter { !$0.isLight }
        let line = steady.isEmpty ? dots : steady
        let current = Self.current(line, measure)
        now = current
        change =
            current.map { Self.change(line, now: $0, measure) } ?? .note(all.isEmpty ? Self.startNote : Self.emptyNote)
        frequency = LiftFrequency(history, since: start, now: today)
    }

    static var startNote: String { String(localized: "Your first working set starts the chart.") }
    static var emptyNote: String { String(localized: "Pick a longer range to see your workouts.") }

    /// Weight when the latest full workout carried some, else reps.
    private static func measure(_ history: ExerciseHistory, bodyweight: Bool) -> Measure {
        if history.isAssisted { return .help }
        let light = history.lightIDs
        let latest = history.sessions.first { session in
            !light.contains(session.id) && session.sets.contains { $0.type.isWork && ($0.reps ?? 0) > 0 }
        }
        let loaded = latest?.sets.contains { $0.type.isWork && ($0.loadLb ?? 0) > 0 } ?? false
        guard loaded else { return .reps }
        return bodyweight ? .added : .weight
    }

    /// The day's heaviest working weight, least help or most reps; nil when the day logged none.
    private static func value(_ sets: [SetInput], _ measure: Measure) -> Double? {
        let work = sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }
        guard !work.isEmpty else { return nil }
        switch measure {
        case .weight: return work.compactMap(\.loadLb).max().flatMap { $0 > 0 ? shown($0) : nil }
        case .added: return shown(work.map { $0.loadLb ?? 0 }.max() ?? 0)
        case .help: return shown(work.map { $0.loadLb ?? 0 }.min() ?? 0)
        case .reps: return work.compactMap(\.reps).max().map(Double.init)
        }
    }

    private static func shown(_ pounds: Double) -> Double {
        // As the app writes the weight, so 80 kg entered in pounds isn't 79.83.
        Double(loadText(pounds)) ?? WeightUnit.current.fromPounds(pounds)
    }

    /// The best of the last three workouts, none from before a break of three weeks.
    private static func current(_ dots: [Dot], _ measure: Measure) -> Double? {
        let back = ExerciseHistory.gaps(dots.map(\.date)).last?.end ?? .distantPast
        let values = dots.filter { $0.date >= back }.suffix(recent).map(\.value)
        return measure == .help ? values.min() : values.max()
    }

    private static func change(_ dots: [Dot], now: Double, _ measure: Measure) -> Change {
        guard dots.count > 1, let first = dots.first, let last = dots.last else {
            return .note(dots.first.map { "On \($0.date.formatted(.dateTime.month(.abbreviated).day()))" } ?? startNote)
        }
        if let best = bestBeforeBreak(dots, now: now, measure) {
            let day = best.date.formatted(.dateTime.month(.abbreviated).day())
            return .note("Your best is \(text(best.value, measure)), from \(day)")
        }
        // Three weeks or more at one weight, and at least half the range: the news is that it holds.
        let sinceBetter = dots[((dots.lastIndex { beats($0.value, now, measure) } ?? -1) + 1)...]
        if let reached = sinceBetter.first(where: { $0.value == now }) {
            let held = last.date.timeIntervalSince(reached.date)
            let span = last.date.timeIntervalSince(first.date)
            if held >= stuckDays * 86_400, held * 2 >= span {
                return .note("Same \(ExerciseScreen.since(reached.date))")
            }
        }
        let moved = now - first.value
        let since = ExerciseScreen.since(first.date)
        guard abs(moved) >= 0.01 else { return .note("Same \(since)") }
        let size = text(abs(moved), measure)
        if measure == .help {
            return moved < 0 ? .better("\(size) less", since: since) : .note("\(size) more \(since)")
        }
        return moved > 0 ? .better(size, since: since) : .note("\(size) lower \(since)")
    }

    private static func beats(_ value: Double, _ now: Double, _ measure: Measure) -> Bool {
        measure == .help ? value < now : value > now
    }

    /// The best from before the last break of three weeks, while the lift is still under it.
    private static func bestBeforeBreak(_ dots: [Dot], now: Double, _ measure: Measure) -> Dot? {
        guard measure != .help, let gap = ExerciseHistory.gaps(dots.map(\.date)).last else { return nil }
        let best = dots.filter { $0.date <= gap.start }.max { $0.value < $1.value }
        return best.flatMap { $0.value > now ? $0 : nil }
    }

    /// "60 lb" or "2 reps".
    static func text(_ value: Double, _ measure: Measure) -> String {
        "\(decimalText(value)) \(measure.unit(value))"
    }

    /// The dots that name their weight, while there are few enough to read:
    /// the first at each new weight.
    var labelled: Set<String> {
        guard dots.count <= 8 else { return [] }
        var last: Double?
        return Set(
            dots.compactMap { dot in
                defer { last = dot.value }
                return dot.value == last ? nil : dot.id
            })
    }
}

nonisolated extension LiftDots {
    /// Builds the chart off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory, since start: Date, bodyweight: Bool) async -> LiftDots {
        LiftDots(history, since: start, bodyweight: bodyweight)
    }
}
