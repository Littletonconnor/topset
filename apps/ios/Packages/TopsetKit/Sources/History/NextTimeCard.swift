import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What the progression rule has you do next time, the same target the
/// workout shows ("100 × 7" and its one line of why), over what you did last
/// time, every working set, heaviest first. Before the first time it says what to start with.
struct NextTimeCard: View {
    let next: (target: String, because: String)?
    let last: LastTime?
    /// The lift has never been done.
    var isFirst = false

    var body: some View {
        if next != nil || last != nil {
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    if let next { target(next) }
                    if next != nil, last != nil { Divider().overlay(Palette.separator) }
                    if let last { sets(last) }
                }
            }
        }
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

    private func sets(_ last: LastTime) -> some View {
        SideBySide(alignment: .firstTextBaseline) {
            Text(verbatim: Self.label(last.date))
                .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
        } trailing: {
            SetLineView(line: last.line, style: .callout, stacked: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// "Last time, Mon, Dec 14".
    static func label(_ date: Date) -> String {
        "\(String(localized: "Last time")), \(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
    }

    /// "100 × 7", "100 × 6–8", or nil before the rule has a load and reps.
    /// - Parameter opening: the lift in the program's next workout that has it.
    ///   Its reps win when the rule's were worked out on a day with another range or load.
    static func target(_ stats: ExerciseStats, opening: NextOpening? = nil) -> String? {
        guard let reps = reps(stats, opening: opening) else { return nil }
        let text = range(reps)
        guard let load = opening?.loadLb ?? stats.nextLoadLb, load > 0 else { return "\(text) reps" }
        return "\(loadText(load)) × \(text)"
    }

    /// What to do the first time: the program's weight and reps when it has the
    /// lift, else how to find a weight.
    static func first(_ opening: NextOpening?) -> (target: String, because: String) {
        let how = String(localized: "Your first sets find your weight.")
        guard let reps = opening?.reps else { return (String(localized: "A light weight"), how) }
        let text = range(reps)
        guard let load = opening?.loadLb, load > 0 else {
            return (String(localized: "\(text) reps"), String(localized: "Start light. \(how)"))
        }
        return ("\(loadText(load)) × \(text)", opening?.because ?? "")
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
