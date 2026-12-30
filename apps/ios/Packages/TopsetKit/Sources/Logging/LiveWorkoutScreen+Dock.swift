import DesignSystem
import Store
import SwiftUI
import Training

/// What floats under the thumb. It appears only when it has something to
/// say: the rest bar between sets (then "Go" for a moment once rest is up,
/// with the next set's Log while another lift is on screen), Add an exercise on an empty workout, Finish once
/// every set is logged. Sets themselves are logged in their rows.
extension LiveWorkoutScreen {
    @ViewBuilder
    func dock(_ progress: WorkoutProgress) -> some View {
        let action = dockAction(progress)
        let rest = rest(progress)
        if let attempt = attemptNow(progress) {
            attemptDock(attempt)
        } else if action != nil || rest != nil {
            WorkoutDock(
                action: rest == nil ? action : nil,
                rest: rest,
                restTucked: $restTucked,
                handlers: .init(
                    action: { perform(action) },
                    addRest: { log.adjustRest(of: workout, by: 15) },
                    skipRest: { skipRest() },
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
        let isHere = nextIsHere(progress)
        if resting, let endsAt = workout.restEndsAt {
            return WorkoutDock.Rest(
                phase: .resting(endsAt: endsAt, totalSeconds: workout.restTotalSeconds),
                upNext: next.map(upNext),
                logTitle: nil, nextIsHere: isHere)
        }
        guard let next else { return nil }
        let logTitle = Self.logTitle(label(of: next))
        // Go has been seen, and the set's own card has the check.
        guard !(isHere && goSeen) else { return nil }
        if goNext {
            return WorkoutDock.Rest(
                phase: .superset, upNext: upNext(next), logTitle: logTitle, nextIsHere: isHere)
        }
        guard let since = restOverAt else { return nil }
        return WorkoutDock.Rest(
            phase: .over(since: since), upNext: upNext(next), logTitle: logTitle, nextIsHere: isHere)
    }

    /// True while the page on screen is the one with the next set's card.
    private func nextIsHere(_ progress: WorkoutProgress) -> Bool {
        guard let lift = progress.current?.exercise else { return true }
        let next = lift.id
        // Each move of a HIIT workout is on its own page.
        if lift.isCircuit { return (open ?? progress.opening) == next }
        return progress.block(of: open ?? progress.opening)?.contains { $0.exercise.id == next } ?? false
    }

    /// Go shows for three seconds each time a rest ends or a superset moves on.
    func followGo() async {
        goSeen = false
        guard restOverAt != nil || goNext else { return }
        try? await Task.sleep(for: .seconds(RestDock.blueSeconds))
        if !Task.isCancelled { goSeen = true }
    }

    /// Changes with each Go: a rest that ran out, or a superset's set logged with its partner next.
    var goKey: [Double] { [restOverAt?.timeIntervalSinceReferenceDate ?? 0, goNext ? Double(logTick) : 0] }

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
            figure += effort.after(rpe)
        }
        return UpNext(lift: set.exercise?.name ?? "", set: "\(which) · \(figure)", figure: figure)
    }

    /// "Back Squat · Set 2 · 240 × 4 @ 8", for VoiceOver when rest is over.
    func upNextLine(_ set: WorkoutSet) -> String {
        let next = upNext(set)
        return "\(next.lift) · \(next.set)"
    }
}
