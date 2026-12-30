import DesignSystem
import Store
import SwiftUI
import Training

/// The live workout's toolbar (Minimize, the workout's clock, Ask your AI once one is connected, about the program
/// day or for a workout while there are no lifts, Finish) and its empty state.
extension LiveWorkoutScreen {
    /// The lifts under their strip, or what to start with.
    @ViewBuilder
    func content(_ progress: WorkoutProgress) -> some View {
        if progress.entries.isEmpty {
            EmptyWorkoutView(athlete: athlete, isScrolled: $emptyScrolled, onPick: startLift) { waitingChange }
        } else {
            VStack(spacing: Space.s2) {
                strip(progress)
                UnsavedNotice().padding(.horizontal, Space.s4)
                pager(progress)
            }
        }
    }

    /// A lift tapped on the empty workout.
    private func startLift(_ id: String) {
        guard let exercise = Catalog.exercise(id) else { return }
        Diagnostics.note("lift picked", area: "workout", ["from": .name("empty workout")])
        add(exercise)
    }

    /// What Ask your AI opens: the program day, or a workout for today while this one is empty.
    private var askLink: WorkoutLink? {
        if let plan { return .ask(plan) }
        return workout.exercises.isEmpty ? .askSession(date: workout.startedAt) : nil
    }

    /// The clock takes the sky's ink while it is over the empty workout's.
    private var clockScheme: ColorScheme {
        workout.exercises.isEmpty && !emptyScrolled ? TrailLight(at: skyTime ?? .now).scheme : scheme
    }

    @ToolbarContentBuilder
    func toolbar(_ progress: WorkoutProgress) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            // The system's collapse sign, as Music and Maps use for a sheet that shrinks.
            Button(action: minimize) {
                Image(systemName: "chevron.down")
            }
            .accessibilityLabel("Minimize")
            .disabled(practice != nil)
        }
        ToolbarItem(placement: .principal) {
            clockMenu.environment(\.colorScheme, clockScheme)
        }
        if let askLink, hasAI {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Ask your AI", systemImage: "sparkles") { sheet = .link(askLink) }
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
