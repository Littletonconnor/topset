import DesignSystem
import Store
import SwiftUI
import Training

/// One lift of the first month: day 1 and now on a line with what it gained,
/// or what to go for next time when it didn't go up.
struct FirstMonthRow: View {
    let lift: FirstMonth.Lift
    /// "80 × 11", when the lift is still to go up.
    let next: String?

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 36)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.name(lift.id)).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                    Text(verbatim: Self.detail(lift, next: next))
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            } trailing: {
                if let gain = FirstMonthText.gain(lift) {
                    Text(verbatim: gain)
                        .font(.topsetHeadline)
                        .monospacedDigit()
                        .foregroundStyle(lift.isUp ? Palette.statusUp : Palette.ink2)
                }
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    /// "80 → 100 lb", or "60 × 12 both times. Go for 65 × 8 next."
    static func detail(_ lift: FirstMonth.Lift, next: String?) -> String {
        let moved = FirstMonthText.detail(lift)
        guard !lift.isUp, let next else { return moved }
        return String(localized: "\(moved). Go for \(next) next.")
    }
}
