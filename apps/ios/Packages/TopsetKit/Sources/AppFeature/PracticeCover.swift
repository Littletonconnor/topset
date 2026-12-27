import Store
import SwiftUI

/// The guide's practice pages, asked for from Today or from You › Guide.
struct PracticeStart: Identifiable {
    var page = GuidePage.log
    /// Racing a friend is a page only from You: on the first day there is no
    /// friend to race, and no set of their own to race with.
    var hasRace = true

    var id: String { page.rawValue }
}

/// The practice pages over the tabs. They run on a database of their own, so
/// a workout under way is untouched behind them.
struct PracticeCover: ViewModifier {
    let athlete: Athlete
    @Binding var start: PracticeStart?
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content.fullScreenCover(item: $start, onDismiss: onDismiss) { start in
            GuideFlow(athlete: athlete, start: start) { self.start = nil }
        }
    }
}
