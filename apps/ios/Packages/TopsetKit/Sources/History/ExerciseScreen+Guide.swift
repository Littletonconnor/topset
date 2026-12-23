import DesignSystem
import Store
import SwiftUI

/// How to do the lift: one row under the name once it has history, the
/// whole guide in place before that.
extension ExerciseScreen {
    /// Opens the lift's cues. Nothing on a lift the lifter made.
    @ViewBuilder var guideRow: some View {
        if LiftGuide.of(exerciseID) != nil {
            Button {
                showsGuide = true
            } label: {
                HStack(spacing: Space.s3) {
                    Text("How to do it").font(.topsetBody).foregroundStyle(Palette.ink)
                    Spacer(minLength: 0)
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
                .cardSurface()
            }
            .buttonStyle(.plain)
        }
    }

    /// The page of a lift with no workouts yet: how to do it, then what
    /// logging it once starts.
    @ViewBuilder var firstTime: some View {
        if let guide = LiftGuide.of(exerciseID) {
            LiftGuideView(guide)
            Text("Log this lift once and your max and workouts start here.")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        } else {
            ContentUnavailableView(
                "Your workouts show here", systemImage: "chart.xyaxis.line",
                description: Text("Log this lift once and its page starts with that workout."))
        }
    }
}
