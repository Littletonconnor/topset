import DesignSystem
import Store
import SwiftUI

/// The glass dock under the thumb. It appears only when it has something to
/// say: the RPE pills after a working set, the rest timer between sets, Add
/// an exercise on an empty workout, Finish once every set is logged. Sets
/// themselves are logged in their rows.
extension LiveWorkoutScreen {
    @ViewBuilder
    func dock(_ progress: WorkoutProgress) -> some View {
        let action = dockAction(progress)
        let rest = rest(progress)
        if action != nil || rest != nil || rpeSet != nil {
            WorkoutDock(
                action: action,
                rest: rest,
                rpe: rpeSet.map { (label: label(of: $0), onPick: rate) },
                onAction: { perform(action) },
                onAdjustRest: { log.adjustRest(of: workout, by: $0) },
                onSkipRest: { log.endRest(of: workout) }
            )
        }
    }

    func dockAction(_ progress: WorkoutProgress) -> WorkoutDock.Action? {
        guard !progress.entries.isEmpty else { return .addExercise }
        return progress.current == nil ? .finish : nil
    }

    func perform(_ action: WorkoutDock.Action?) {
        switch action {
        case .addExercise: sheet = .picker
        case .finish: finish()
        case nil: break
        }
    }

    private func rest(_ progress: WorkoutProgress) -> WorkoutDock.Rest? {
        guard resting, let endsAt = workout.restEndsAt else { return nil }
        let upNext = progress.current.map { set in
            let label = label(of: set)
            let which = label == "W" ? String(localized: "warm-up") : String(localized: "set \(label)")
            let name = set.exercise?.name ?? ""
            return String(localized: "Next: \(name) \(which) · \(WorkoutProgress.figure(of: set))")
        }
        return WorkoutDock.Rest(endsAt: endsAt, totalSeconds: workout.restTotalSeconds, upNext: upNext)
    }
}
