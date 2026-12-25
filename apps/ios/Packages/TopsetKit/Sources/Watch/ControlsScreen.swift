import SwiftUI
import Training
import WatchSync

/// Everything but logging: finish, and changes to what's left.
struct ControlsScreen: View {
    let model: WristModel
    let workout: WorkoutCopy
    /// Back to the workout, to see what the tap did.
    let onDone: () -> Void
    @State private var askingToFinish = false

    private var setsLeft: Int { workout.progress.total - workout.progress.done }

    var body: some View {
        List {
            Button("Finish", systemImage: "checkmark") { askToFinish() }
            Button("Add set", systemImage: "plus") {
                model.addSet()
                onDone()
            }
            if workout.next != nil {
                Button("Skip lift", systemImage: "forward.end") {
                    model.skipLift()
                    onDone()
                }
            }
            if workout.lastLogged != nil {
                Button("Undo last set", systemImage: "arrow.uturn.backward") {
                    model.undoLast()
                    onDone()
                }
            }
        }
        .navigationTitle(workout.name)
        .confirmationDialog(question, isPresented: $askingToFinish, titleVisibility: .visible) {
            if workout.hasWorkingSet {
                Button("Finish") { model.finish() }
            } else {
                Button("Discard workout", role: .destructive) { model.finish() }
            }
        }
    }

    private var question: LocalizedStringKey {
        if !workout.hasWorkingSet { return "No working sets yet" }
        return setsLeft == 1 ? "Finish with 1 set left?" : "Finish with \(setsLeft) sets left?"
    }

    private func askToFinish() {
        if workout.hasWorkingSet, setsLeft == 0 { model.finish() } else { askingToFinish = true }
    }
}

/// Every set is logged.
struct AllDoneScreen: View {
    let onFinish: () -> Void

    var body: some View {
        VStack {
            Spacer()
            Text("All sets done").font(.title3.bold())
            Spacer()
            Button("Finish", action: onFinish)
                .buttonStyle(.borderedProminent)
                .handGestureShortcut(.primaryAction)
        }
    }
}
