import Store
import SwiftUI

/// The guide's practice pages over the tabs, from You › Guide. They run on a
/// database of their own, so a workout under way is untouched behind them.
struct PracticeCover: ViewModifier {
    let athlete: Athlete
    @Binding var shown: Bool

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $shown) {
            GuideFlow(athlete: athlete, start: .log, isReplaying: true) { shown = false }
        }
    }
}
