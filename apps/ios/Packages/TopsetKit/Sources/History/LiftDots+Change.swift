import Foundation
import Store
import Training

/// Where the weight is now, how far it moved, and the words for it.
nonisolated extension LiftDots {
    /// The number the dots end at, read as every list reads it.
    static func current(_ dots: [Dot], _ measure: LiftMeasure) -> Double? {
        LiftNumber.current(dots.map { .init(date: $0.date, value: $0.value) }, measure)
    }

    static func change(_ dots: [Dot], now: Double, _ measure: LiftMeasure) -> Change {
        guard dots.count > 1, let first = dots.first, let last = dots.last else {
            guard let day = dots.first?.date.formatted(.dateTime.month(.abbreviated).day()) else {
                return .note(startNote)
            }
            return .note(String(localized: "On \(day)"))
        }
        // "Stronger" is already against the first workout, so it only needs the day.
        if measure == .gain { return .note(LiftGain.sinceText(first.date)) }
        if let best = bestBeforeBreak(dots, now: now, measure) {
            let day = best.date.formatted(.dateTime.month(.abbreviated).day())
            return .note(String(localized: "Best: \(measure.text(best.value)), from \(day)"))
        }
        // Three weeks or more at one weight, and at least half the range: the news is that it holds.
        let sinceBetter = dots[((dots.lastIndex { measure.beats($0.value, now) } ?? -1) + 1)...]
        if let reached = sinceBetter.first(where: { $0.value == now }) {
            let held = last.date.timeIntervalSince(reached.date)
            let span = last.date.timeIntervalSince(first.date)
            if held >= stuckDays * 86_400, held * 2 >= span {
                return .note(String(localized: "Same \(LiftGain.sinceText(reached.date))"))
            }
        }
        let moved = now - first.value
        let since = LiftGain.sinceText(first.date)
        guard abs(moved) >= 0.01 else { return .note(String(localized: "Same \(since)")) }
        let size = measure.text(abs(moved))
        guard measure.beats(first.value, now) else { return .better(size, since: since) }
        return .note(measure.short(size, since: since))
    }

    /// The best from before the last break of three weeks, while the lift is still under it.
    private static func bestBeforeBreak(_ dots: [Dot], now: Double, _ measure: LiftMeasure) -> Dot? {
        guard measure != .help, let gap = ExerciseHistory.gaps(dots.map(\.date)).last else { return nil }
        let best = dots.filter { $0.date <= gap.start }.max { measure.beats($1.value, $0.value) }
        return best.flatMap { measure.beats($0.value, now) ? $0 : nil }
    }
}
