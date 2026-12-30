import Store
import Training

/// Logging a set, the same way from the workout page, its dock and the Lock
/// Screen: a set missing a number never logs, the next mini set or drop is
/// planned, and the rest starts or ends.
enum SetCheck {
    /// The first number a set still needs before it can log, as the keypad
    /// field to open on; nil when it has them all.
    static func missingField(_ set: WorkoutSet) -> SetEntry.Field? {
        guard let exercise = set.exercise else { return nil }
        let columns = exercise.columns
        let input = set.input
        if columns.isComplete(input, needsWeight: SetTyping.needsWeight(set.exercise)) { return nil }
        if columns.hasLoad, input.loadLb == nil, SetTyping.needsWeight(set.exercise) { return .weight }
        return columns.columns.lazy.map(SetEntry.Field.init).first { $0 != .weight } ?? .reps
    }

    /// Logs the set as shown; false, with nothing written, while it misses a number.
    @discardableResult
    static func log(_ set: WorkoutSet, via: WorkoutSet.Via, with log: WorkoutLog, athlete: Athlete?) -> Bool {
        guard missingField(set) == nil else { return false }
        // Rest-pause, myo-reps and drop sets: the next mini set or drop comes first.
        log.planPart(after: set)
        // In a superset the next lift of the round follows straight away, and
        // after a lift's last set the next exercise does: no rest runs on.
        if let workout = set.exercise?.workout, workout.restEndsAt != nil,
            goesStraightOn(after: set) || RestPolicy.endsLift(set)
        {
            log.endRest(of: workout)
        }
        log.log(set, via: via, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
        return true
    }

    /// Whether the round's next lift follows with no rest: in a superset, or a HIIT workout set to no rest.
    static func goesStraightOn(after set: WorkoutSet) -> Bool {
        SupersetOrder.roundContinues(after: set) && (set.exercise?.circuitRestSeconds ?? 0) == 0
    }

    /// Moves the loads still to come off the app's screen, as the workout
    /// page does with a toast: a set off its target, a top set's back-offs.
    static func moveLoads(after set: WorkoutSet, with log: WorkoutLog) {
        guard let exercise = set.exercise, !exercise.isCircuit else { return }
        log.asOne { log in
            log.adjustLoads(after: set, learning: log.isUnsure(of: exercise))
            log.todayLoads(after: set)
        }
    }
}
