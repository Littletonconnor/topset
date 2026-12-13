import DesignSystem
import Store
import SwiftUI

/// The live workout's toolbar (Minimize, the name and clock, Ask your AI on a
/// program day, Finish) and its empty state.
extension LiveWorkoutScreen {
    var emptyState: some View {
        ContentUnavailableView {
            Label("Empty workout", glyph: "dumbbell")
        } description: {
            Text("Add the first exercise. It shows last time and pre-fills the numbers, so logging a set is one tap.")
        }
    }

    @ToolbarContentBuilder
    func toolbar(_ progress: WorkoutProgress) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Minimize", glyph: "chevron.down", action: onMinimize)
        }
        ToolbarItem(placement: .principal) {
            VStack(spacing: 0) {
                Text(workout.name).font(.topsetHeadline)
                Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                    .monospacedDigit()
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
        }
        if let plan {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Ask your AI", glyph: "sparkles") { sheet = .link(.ask(plan, exerciseID: nil)) }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Finish", action: askToFinish)
                .fontWeight(.bold)
                .foregroundStyle(Palette.accentText)
                .confirmationDialog(
                    Text("Finish \(workout.name)?"), isPresented: $confirmingFinish, titleVisibility: .visible
                ) {
                    Button("Finish and save", action: finish)
                    Button("Keep going", role: .cancel) {}
                } message: {
                    Text(finishMessage)
                }
                .confirmationDialog(
                    "Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible
                ) {
                    Button("Discard workout", role: .destructive, action: discard)
                } message: {
                    Text("No sets are logged yet, so no workout is saved.")
                }
        }
    }
}
