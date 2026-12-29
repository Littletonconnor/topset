import DesignSystem
import Store
import SwiftUI

/// The first workout after weeks away, on Workout complete: the two lifts that kept the most.
struct SummaryBack: View {
    let back: WorkoutSummaryText.Back
    @ScaledMetric(relativeTo: .body) private var drawing: CGFloat = 40

    var body: some View {
        VStack(spacing: Space.s3) {
            ForEach(back.lifts) { lift in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(lift.id, size: min(drawing, 56))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: lift.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: lift.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Space.s4)
        .cardSurface()
    }
}
