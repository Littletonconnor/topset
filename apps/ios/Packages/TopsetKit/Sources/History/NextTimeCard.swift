import DesignSystem
import Store
import SwiftUI
import Training

/// What the progression rule has you do next time, the same target the
/// workout shows: "100 × 7", and its one line of why.
struct NextTimeCard: View {
    let target: String
    let because: String

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                SectionLabel("Next time")
                Text(verbatim: target)
                    .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
                if !because.isEmpty {
                    Text(verbatim: because)
                        .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "100 × 7", "100 × 6–8", or nil before the rule has a load and reps.
    /// - Parameter opening: the lift in the program's next workout that has it.
    ///   Its reps win when the rule's were worked out on a day with another range or load.
    static func target(_ stats: ExerciseStats, opening: NextOpening? = nil) -> String? {
        guard let reps = reps(stats, opening: opening) else { return nil }
        let text =
            reps.min == reps.max ? decimalText(reps.min) : "\(decimalText(reps.min))\u{2013}\(decimalText(reps.max))"
        guard let load = opening?.loadLb ?? stats.nextLoadLb, load > 0 else { return "\(text) reps" }
        return "\(loadText(load)) × \(text)"
    }

    private static func reps(_ stats: ExerciseStats, opening: NextOpening?) -> Bounds? {
        guard let planned = opening?.reps else { return stats.nextReps }
        guard let rule = stats.nextReps, opening?.loadLb == stats.nextLoadLb,
            rule.min >= planned.min, rule.max <= planned.max
        else { return planned }
        return rule
    }
}
