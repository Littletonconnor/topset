import DesignSystem
import Store
import SwiftUI
import Training

/// The live workout's toolbar (Minimize, the workout's clock, Ask your AI on a
/// program day once one is connected, Finish) and its empty state.
extension LiveWorkoutScreen {
    var emptyState: some View {
        EmptyWorkoutView(onAsk: plan == nil ? { sheet = .link(.askSession(date: workout.startedAt)) } : nil)
    }

    @ToolbarContentBuilder
    func toolbar(_ progress: WorkoutProgress) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            // The system's collapse sign, as Music and Maps use for a sheet that shrinks.
            Button(action: onMinimize) {
                Image(systemName: "chevron.down")
            }
            .accessibilityLabel("Minimize")
            .disabled(practice != nil)
        }
        ToolbarItem(placement: .principal) {
            // Only the clock, centred in one line: the lift is the page's title, and the
            // workout's name is on the finish question and the Live Activity.
            Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                .font(.topsetHeadline).monospacedDigit()
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .frame(minWidth: 72)
                .accessibilityLabel(Text(verbatim: workout.name))
                .accessibilityValue(Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false))
        }
        if let plan, hasAI {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Ask your AI", systemImage: "sparkles") { sheet = .link(.ask(plan)) }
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
                    Text("Finish \(workout.name)?"), isPresented: $confirmingRPE, titleVisibility: .visible
                ) {
                    Button(effort.ask, action: addMissingRPE)
                    Button("Finish and save", action: finish)
                    Button("Keep going", role: .cancel) {}
                } message: {
                    Text(rpeMessage)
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
