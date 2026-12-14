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
            Text("Add the first exercise. It’ll show what you did last time and pre-fill the numbers.")
        }
    }

    @ToolbarContentBuilder
    func toolbar(_ progress: WorkoutProgress) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            // The system's collapse sign, as Music and Maps use for a sheet that shrinks.
            Button(action: onMinimize) {
                Image(glyph: "chevron.down")
            }
            .accessibilityLabel("Minimize")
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
                    Button("Discard workout", role: .destructive, action: discard)
                    Button("Keep going", role: .cancel) {}
                } message: {
                    Text(finishMessage)
                }
                .confirmationDialog(
                    "Discard this workout?", isPresented: $confirmingDiscard, titleVisibility: .visible
                ) {
                    Button("Discard workout", role: .destructive, action: discard)
                    Button("Keep going", role: .cancel) {}
                } message: {
                    Text(discardMessage)
                }
        }
    }
}
