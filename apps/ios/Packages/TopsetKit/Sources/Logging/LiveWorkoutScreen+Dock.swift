import DesignSystem
import Store
import SwiftUI

/// The dock for the page on screen: Log set for its next set, Next once the
/// exercise is done, Finish on the list, and the rest timer in between sets.
extension LiveWorkoutScreen {
    func dock(_ progress: WorkoutProgress) -> some View {
        let action = dockAction(progress)
        return WorkoutDock(
            action: action,
            rest: rest(progress),
            rpe: rpeSet.map { (label: label(of: $0), onPick: rate) },
            onAction: { perform(action, progress: progress) },
            onAdjustRest: { log.adjustRest(of: workout, by: $0) },
            onSkipRest: { log.endRest(of: workout) }
        )
    }

    func dockAction(_ progress: WorkoutProgress) -> WorkoutDock.Action {
        guard !progress.entries.isEmpty else { return .addExercise }
        guard let entry = progress.entry(page) else { return .finish }
        if let set = entry.next {
            return .log(setID: set.id, title: title(of: set), figure: WorkoutProgress.figure(of: set))
        }
        if let next = progress.nextOpen(after: page) {
            return .next(page: next.exercise.id, name: next.exercise.name)
        }
        return .finish
    }

    func perform(_ action: WorkoutDock.Action, progress: WorkoutProgress) {
        switch action {
        case .log(let setID, _, _):
            if let set = progress.entry(page)?.sets.first(where: { $0.id == setID }) { toggle(set, via: .dock) }
        case .next(let next, _):
            withAnimation(.snappy) { page = next }
        case .addExercise:
            sheet = .picker
        case .finish:
            finish()
        }
    }

    /// "Log set 2", or "Log warm-up".
    func title(of set: WorkoutSet) -> String {
        let label = label(of: set)
        return label == "W" ? String(localized: "Log warm-up") : String(localized: "Log set \(label)")
    }

    private func rest(_ progress: WorkoutProgress) -> WorkoutDock.Rest? {
        guard resting, let endsAt = workout.restEndsAt else { return nil }
        let next = progress.entry(page)?.next ?? progress.current
        let upNext = next.map { set in
            let label = label(of: set)
            let which = label == "W" ? String(localized: "warm-up") : String(localized: "set \(label)")
            return String(localized: "Next: \(which) · \(WorkoutProgress.figure(of: set))")
        }
        return WorkoutDock.Rest(endsAt: endsAt, totalSeconds: workout.restTotalSeconds, upNext: upNext)
    }
}
