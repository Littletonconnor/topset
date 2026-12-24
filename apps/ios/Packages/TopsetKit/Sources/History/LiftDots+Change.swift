import Foundation
import Store
import Training

/// Where the weight is now, how far it moved, and the words for it.
nonisolated extension LiftDots {
    /// The best of the last three workouts, none from before a break of three weeks.
    static func current(_ dots: [Dot], _ measure: Measure) -> Double? {
        let back = ExerciseHistory.gaps(dots.map(\.date)).last?.end ?? .distantPast
        let values = dots.filter { $0.date >= back }.suffix(recent).map(\.value)
        return measure.lessIsBetter ? values.min() : values.max()
    }

    static func change(_ dots: [Dot], now: Double, _ measure: Measure) -> Change {
        guard dots.count > 1, let first = dots.first, let last = dots.last else {
            guard let day = dots.first?.date.formatted(.dateTime.month(.abbreviated).day()) else {
                return .note(startNote)
            }
            return .note(String(localized: "On \(day)"))
        }
        // The percent is already counted from the first workout, so it only needs the day.
        if measure == .gain { return .note(ExerciseScreen.since(first.date)) }
        if let best = bestBeforeBreak(dots, now: now, measure) {
            let day = best.date.formatted(.dateTime.month(.abbreviated).day())
            return .note(String(localized: "Your best is \(text(best.value, measure)), from \(day)"))
        }
        // Three weeks or more at one weight, and at least half the range: the news is that it holds.
        let sinceBetter = dots[((dots.lastIndex { beats($0.value, now, measure) } ?? -1) + 1)...]
        if let reached = sinceBetter.first(where: { $0.value == now }) {
            let held = last.date.timeIntervalSince(reached.date)
            let span = last.date.timeIntervalSince(first.date)
            if held >= stuckDays * 86_400, held * 2 >= span {
                return .note(String(localized: "Same \(ExerciseScreen.since(reached.date))"))
            }
        }
        let moved = now - first.value
        let since = ExerciseScreen.since(first.date)
        guard abs(moved) >= 0.01 else { return .note(String(localized: "Same \(since)")) }
        let size = text(abs(moved), measure)
        guard beats(first.value, now, measure) else { return .better(size, since: since) }
        return switch measure {
        case .help: .note(String(localized: "\(size) more \(since)"))
        case .speed, .splitTime: .note(String(localized: "\(size) slower \(since)"))
        case .weight, .added, .reps, .gain: .note(String(localized: "\(size) lower \(since)"))
        }
    }

    private static func beats(_ value: Double, _ now: Double, _ measure: Measure) -> Bool {
        measure.lessIsBetter ? value < now : value > now
    }

    /// The best from before the last break of three weeks, while the lift is still under it.
    private static func bestBeforeBreak(_ dots: [Dot], now: Double, _ measure: Measure) -> Dot? {
        guard measure != .help, let gap = ExerciseHistory.gaps(dots.map(\.date)).last else { return nil }
        let best = dots.filter { $0.date <= gap.start }.max { beats($1.value, $0.value, measure) }
        return best.flatMap { beats($0.value, now, measure) ? $0 : nil }
    }

    /// "60 lb" or "2 reps".
    static func text(_ value: Double, _ measure: Measure) -> String {
        [measure.number(value), measure.unit(value)].compactMap { $0 }.joined(separator: " ")
    }

    static func labelled(_ dots: [Dot]) -> [Dot] {
        guard dots.count <= 8 else { return [] }
        return dots.enumerated().filter { $0.offset == 0 || dots[$0.offset - 1].value != $0.element.value }
            .map(\.element)
    }
}
