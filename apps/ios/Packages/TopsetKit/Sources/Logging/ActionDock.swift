import DesignSystem
import Store
import SwiftUI

/// The glass dock pinned to the bottom of the live workout: the RPE strip
/// after a working set, the rest timer while resting, and the one volt
/// action. The thumb never leaves the bottom third of the screen.
struct ActionDock: View {
    enum Action {
        case log(WorkoutSet, label: String)
        case addExercise
        case finish
    }

    let workout: Workout
    let action: Action
    let rpeSet: (set: WorkoutSet, label: String)?
    let onAction: () -> Void
    let onRate: (Double?) -> Void
    let onAdjustRest: (Int) -> Void

    var body: some View {
        VStack(spacing: Space.s3) {
            if let rpeSet {
                RPEStrip(setLabel: rpeSet.label, onPick: { onRate($0) }, onSkip: { onRate(nil) })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let endsAt = workout.restEndsAt {
                RestTimerView(endsAt: endsAt, totalSeconds: workout.restTotalSeconds, onAdjust: onAdjustRest)
            }
            primary
        }
        .padding(Space.s4)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.dock))
        .padding(.horizontal, Space.s2)
        .padding(.bottom, Space.s1)
        .animation(.snappy, value: rpeSet?.set.id)
        .animation(.snappy, value: workout.restEndsAt == nil)
    }

    @ViewBuilder
    private var primary: some View {
        switch action {
        case .log(let set, let label):
            PrimaryButton(
                "Log set \(label)",
                systemImage: "checkmark",
                detail: WorkoutProgress.figure(of: set),
                action: onAction
            )
        case .addExercise:
            PrimaryButton("Add exercise", systemImage: "plus", action: onAction)
        case .finish:
            PrimaryButton("Finish workout", systemImage: "flag.checkered", action: onAction)
        }
    }
}
