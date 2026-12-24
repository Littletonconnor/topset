import DesignSystem
import Store
import SwiftUI

/// How to do the lift: one row under its chart once it has history, the
/// whole guide in place before that.
extension ExerciseScreen {
    /// The page of a lift with no workouts yet: how to do it, then what
    /// logging it once starts.
    @ViewBuilder var firstTime: some View {
        if let guide = LiftGuide.of(exerciseID) {
            LiftGuideView(guide)
            Text("Log this lift once and its chart starts here.")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        } else {
            Text("Log this lift once and its page starts with that workout.")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }
}
