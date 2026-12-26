import DesignSystem
import Store
import SwiftUI
import Training

/// Max day in the live workout: a lift's working sets are attempts, made or
/// missed from the dock, and each one made asks what was left.
extension LiveWorkoutScreen {
    /// The max day this workout is, read as it opens and after each miss.
    func readAttempts() { maxDay = MaxDayRun.holds(workout.id) }

    /// The lift as the max day keeps it; nil on any other workout, and for a lift added to it.
    func attemptLift(_ exercise: WorkoutExercise?) -> MaxDayRun.Lift? {
        guard let exercise else { return nil }
        return maxDay?.lifts.first { $0.exerciseID == exercise.exerciseID }
    }

    func isAttempt(_ set: WorkoutSet) -> Bool { set.type.isWork && attemptLift(set.exercise) != nil }

    /// The attempt to do on the lift on screen: its warm-ups are done and no rest runs.
    func attemptNow(_ progress: WorkoutProgress) -> WorkoutSet? {
        guard maxDay != nil, !resting, let next = progress.entry(open)?.next, isAttempt(next) else { return nil }
        return next
    }

    /// Missed it and Got it, in place of the check.
    func attemptDock(_ set: WorkoutSet) -> some View {
        ButtonPair {
            SecondaryButton("Missed it") { miss(set) }
            PrimaryButton("Got it") { check(set) }
        }
        .padding(Space.s3)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.dock))
        .padding(.horizontal, Space.s2)
        .padding(.bottom, Space.s1)
        .motionTransition(.fade)
    }

    /// Asks what was left, while another attempt is still to come.
    func askLeft(after set: WorkoutSet) {
        guard set.isLogged, isAttempt(set), log.nextLoad(after: set, left: .one) != nil else { return }
        sheet = .left(set)
    }

    private func miss(_ set: WorkoutSet) {
        let exercise = set.exercise
        restOverAt = nil
        restExercise = exercise?.name
        guard let missed = Motion.animate(.layout, { log.miss(set) }) else { return }
        readAttempts()
        toast = .undo(String(localized: "Attempt missed")) { [log] in
            Motion.animate(.layout) { log.undo(missed) }
            readAttempts()
        }
        guard let exercise, WorkoutProgress(workout).isBlockDone(exercise.id) else { return }
        moveOn(from: exercise.id)
    }

    func leftSheet(_ set: WorkoutSet) -> some View {
        AttemptLeftSheet(
            set: set,
            next: Dictionary(
                uniqueKeysWithValues: MaxDay.Left.allCases.compactMap { left in
                    log.nextLoad(after: set, left: left).map { (left, $0) }
                }),
            onGo: { left in Motion.animate(.layout) { log.pickNext(after: set, left: left) } },
            onStop: { left in
                log.rate(set, rpe: left.rpe)
                guard let exercise = set.exercise else { return }
                Motion.animate(.layout) { log.stopAttempts(at: exercise) }
                moveOn(from: exercise.id)
            })
    }
}
