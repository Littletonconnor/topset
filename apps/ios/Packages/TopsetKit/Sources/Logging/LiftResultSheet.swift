import DesignSystem
import Store
import SwiftUI

/// Everything about one lift of the finished workout, a tap away from the
/// summary: today's sets, any new best, next time's weight, why, and what
/// adds weight after that.
struct LiftResultSheet: View {
    let next: WorkoutResult.NextTime
    let best: WorkoutResult.Best?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s4) {
                    SceneCard(next.exerciseID, title: Text(verbatim: next.name), size: .strip)
                    Card { LiftResultRow(next: next, best: best) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
            }
            .background(Palette.bg)
            .aboveGuideCard()
            .navigationTitle(Text("Next time"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .practiceSpot(.resultSheet)
        .guideCardInSheet()
        // The guide's card stands under the reason, so its sheet opens taller.
        .presentationDetents(practice == nil ? [.medium, .large] : [.fraction(0.72), .large])
    }
}
