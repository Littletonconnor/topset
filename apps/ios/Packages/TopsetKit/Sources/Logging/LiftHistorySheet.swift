import DesignSystem
import Store
import SwiftUI

/// A lift's page without leaving the workout, from its History pill: the
/// same page the History tab opens (your max, frequency, reps at your
/// weights, every session), so the two never read differently. It opens at
/// half height and pulls up to full.
struct LiftHistorySheet: View {
    let exercise: WorkoutExercise
    let links: WorkoutLinks

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            links.content(.exerciseHistory(exerciseID: exercise.exerciseID)) { _ in }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}
