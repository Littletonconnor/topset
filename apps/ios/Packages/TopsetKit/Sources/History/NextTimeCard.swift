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
    static func target(_ stats: ExerciseStats) -> String? {
        guard let low = stats.nextRepsMin else { return nil }
        let high = stats.nextRepsMax ?? low
        let reps = low == high ? decimalText(low) : "\(decimalText(low))\u{2013}\(decimalText(high))"
        guard let load = stats.nextLoadLb, load > 0 else { return "\(reps) reps" }
        return "\(loadText(load)) × \(reps)"
    }
}
