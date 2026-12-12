import DesignSystem
import Store
import SwiftUI

/// The glass dock under the thumb. It appears only when it has something to
/// say: the RPE keys after a set logged with its check, the rest bar between
/// sets (then "Go" and the next set's Log button once rest is up), Add an
/// exercise on an empty workout, Finish once every set is logged. Sets
/// themselves are logged in their rows.
extension LiveWorkoutScreen {
    @ViewBuilder
    func dock(_ progress: WorkoutProgress) -> some View {
        let action = dockAction(progress)
        let rest = rest(progress)
        if action != nil || rest != nil || rpeSet != nil {
            WorkoutDock(
                action: rest == nil ? action : nil,
                rest: rest,
                rpe: rpeSet.map { (label: label(of: $0), onPick: rate) },
                handlers: .init(
                    action: { perform(action) },
                    adjustRest: { log.adjustRest(of: workout, by: $0) },
                    skipRest: {
                        restOverAt = nil
                        log.endRest(of: workout)
                    },
                    openRest: { sheet = .rest },
                    logNext: {
                        restOverAt = nil
                        if let next = progress.current { toggle(next, via: .dock) }
                    },
                    dismissRest: { restOverAt = nil }
                )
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
        let next = progress.current
        if resting, let endsAt = workout.restEndsAt {
            return WorkoutDock.Rest(
                phase: .resting(endsAt: endsAt, totalSeconds: workout.restTotalSeconds),
                upNext: next.map(upNext),
                logTitle: nil)
        }
        guard let since = restOverAt, let next else { return nil }
        return WorkoutDock.Rest(
            phase: .over(since: since),
            upNext: upNext(next),
            logTitle: label(of: next) == "W"
                ? String(localized: "Log warm-up") : String(localized: "Log set \(label(of: next))"))
    }

    /// "Back Squat · set 2 · 240 × 4".
    func upNext(_ set: WorkoutSet) -> String {
        let label = label(of: set)
        let which = label == "W" ? String(localized: "warm-up") : String(localized: "set \(label)")
        let name = set.exercise?.name ?? ""
        return "\(name) · \(which) · \(WorkoutProgress.figure(of: set))"
    }
}
