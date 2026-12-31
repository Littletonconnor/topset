import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What the progression rule has you do next time, the same target the
/// workout shows ("100 lb × 7" and its one line of why). Before the first time it says what to start with.
struct NextTimeCard: View {
    let next: (target: String, because: String)?
    /// The lift has never been done.
    var isFirst = false

    var body: some View {
        if let next { Card { target(next) } }
    }

    private func target(_ next: (target: String, because: String)) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            SectionLabel(isFirst ? "Start with" : "Next time")
            Text(verbatim: next.target)
                .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                .foregroundStyle(Palette.ink)
            if !next.because.isEmpty {
                Text(verbatim: EffortScale.current.reworded(next.because))
                    .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "100 lb × 7", "100 lb × 6–8", or nil before the rule has a load and reps.
    /// - Parameter opening: the lift in the program's next workout that has it.
    ///   Its reps win when the rule's were worked out on a day with another range or load.
    static func target(_ stats: ExerciseStats, opening: NextOpening? = nil) -> String? {
        if let measure = stats.nextMeasure {
            return target(
                measure, loadLb: opening?.loadLb ?? stats.nextLoadLb, exercise: Catalog.exercise(stats.exerciseID))
        }
        guard let reps = reps(stats, opening: opening) else { return nil }
        let text = range(reps)
        guard let load = opening?.loadLb ?? stats.nextLoadLb, load > 0 else {
            return text == "1" ? "1 rep" : "\(text) reps"
        }
        return "\(loadLabel(load)) × \(text)"
    }

    /// What to do the first time: the program's weight and reps when it has the
    /// lift, else how to find a weight.
    static func first(_ opening: NextOpening?) -> (target: String, because: String) {
        let how = String(localized: "Your first sets find your weight.")
        guard let reps = opening?.reps else { return (String(localized: "A light weight"), how) }
        let text = range(reps)
        guard let load = opening?.loadLb, load > 0 else {
            return (
                text == "1" ? String(localized: "1 rep") : String(localized: "\(text) reps"),
                String(localized: "Start light. \(how)")
            )
        }
        return ("\(loadLabel(load)) × \(text)", opening?.because ?? "")
    }

    /// "0:55 hold", "25 lb × 0:55" with weight, or "70 lb × 40 yd" for a carry.
    private static func target(_ measure: MeasureRange, loadLb: Double?, exercise: CatalogExercise?) -> String? {
        let load = loadLb.flatMap { $0 > 0 ? loadLabel($0) : nil }
        if let metres = measure.startMetres {
            let distance = (exercise?.scale ?? .short).text(metres)
            return load.map { "\($0) × \(distance)" } ?? distance
        }
        return measure.startSeconds.map(timeText).map { time in
            load.map { "\($0) × \(time)" } ?? String(localized: "\(time) hold")
        }
    }

    /// What a hold, carry or sprint starts with, the same as in a workout; nil when a program plans it.
    static func start(_ exercise: CatalogExercise?, opening: NextOpening?) -> (target: String, because: String)? {
        guard opening == nil, let exercise,
            let measure = MeasureRange.starting(tracking: exercise.tracking, scale: exercise.scale)
        else { return nil }
        return target(measure, loadLb: nil, exercise: exercise).map {
            ($0, String(localized: "Your first sets show where to build from."))
        }
    }

    /// "8" or "8–10".
    private static func range(_ reps: Bounds) -> String {
        reps.min == reps.max ? decimalText(reps.min) : "\(decimalText(reps.min))\u{2013}\(decimalText(reps.max))"
    }

    private static func reps(_ stats: ExerciseStats, opening: NextOpening?) -> Bounds? {
        guard let planned = opening?.reps else { return stats.nextReps }
        guard let rule = stats.nextReps, opening?.loadLb == stats.nextLoadLb,
            rule.min >= planned.min, rule.max <= planned.max
        else { return planned }
        return rule
    }
}
