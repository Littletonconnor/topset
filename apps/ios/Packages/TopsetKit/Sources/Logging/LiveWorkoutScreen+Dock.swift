import DesignSystem
import Store
import SwiftUI
import Training

/// What floats under the thumb. It appears only when it has something to
/// say: the rest bar between sets (then "Go" and the next set's Log
/// button once rest is up), Add an exercise on an empty workout, Finish once
/// every set is logged. Sets themselves are logged in their rows.
extension LiveWorkoutScreen {
    @ViewBuilder
    func dock(_ progress: WorkoutProgress) -> some View {
        let action = dockAction(progress)
        let rest = rest(progress)
        if action != nil || rest != nil {
            WorkoutDock(
                action: rest == nil ? action : nil,
                rest: rest,
                restTucked: $restTucked,
                handlers: .init(
                    action: { perform(action) },
                    skipRest: {
                        restOverAt = nil
                        goNext = false
                        log.endRest(of: workout)
                    },
                    openRest: { sheet = .rest },
                    logNext: {
                        restOverAt = nil
                        goNext = false
                        if let next = progress.current { toggle(next, via: .dock) }
                    },
                    dismissRest: {
                        restOverAt = nil
                        goNext = false
                    }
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
        case .finish: askToFinish()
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
        guard let next else { return nil }
        let logTitle = Self.logTitle(label(of: next))
        if goNext {
            return WorkoutDock.Rest(phase: .superset, upNext: upNext(next), logTitle: logTitle)
        }
        guard let since = restOverAt else { return nil }
        return WorkoutDock.Rest(phase: .over(since: since), upNext: upNext(next), logTitle: logTitle)
    }

    /// "Log set 2", "Log warm-up", "Log mini set", "Log drop".
    static func logTitle(_ label: String) -> String {
        switch label {
        case "+": String(localized: "Log mini set")
        case "↓": String(localized: "Log drop")
        case let warmUp where warmUp.hasPrefix("W"): String(localized: "Log warm-up")
        default: String(localized: "Log set \(label)")
        }
    }

    /// "Back Squat" and "Set 2 · 240 × 4 @ 8": the set as load × reps @ RPE,
    /// with the RPE it aims for. Warm-ups never have one.
    func upNext(_ set: WorkoutSet) -> UpNext {
        let label = label(of: set)
        let warmUp = label.hasPrefix("W")
        let which = WorkoutProgress.title(ofLabel: label)
        var figure = WorkoutProgress.figure(of: set)
        if !warmUp, let rpe = set.rpe {
            figure += effort == .rpe ? " @ \(decimalText(rpe))" : ", \(effort.rated(rpe))"
        }
        return UpNext(
            exerciseID: set.exercise?.exerciseID ?? "other", lift: set.exercise?.name ?? "",
            set: "\(which) · \(figure)", figure: figure)
    }

    /// "Back Squat · Set 2 · 240 × 4 @ 8", for VoiceOver when rest is over.
    func upNextLine(_ set: WorkoutSet) -> String {
        let next = upNext(set)
        return "\(next.lift) · \(next.set)"
    }
}
