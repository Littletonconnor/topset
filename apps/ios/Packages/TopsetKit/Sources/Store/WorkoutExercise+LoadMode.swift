import Training

extension WorkoutExercise {
    /// How this lift's weight is logged today: the weight, the weight added
    /// to bodyweight, or reps alone.
    public var loadMode: LoadMode {
        guard let exercise = Catalog.exercise(exerciseID) else { return .weight }
        if isCircuit { return circuitLoadMode(exercise.traits) }
        return LoadMode.of(
            exercise.traits,
            chosen: chosenLoadMode,
            loaded: sets.contains { ($0.loadLb ?? 0) > 0 },
            isNew: lastTime == nil
        )
    }

    /// A HIIT workout's move takes a weight only when it was given one: a goblet squat may be done with none.
    private func circuitLoadMode(_ traits: ExerciseTraits) -> LoadMode {
        let hasLoad = chosenLoadMode.map { $0 != .repsOnly } ?? sets.contains { ($0.loadLb ?? 0) > 0 }
        guard hasLoad else { return .repsOnly }
        return LoadMode.canSwitch(traits) ? .added : .weight
    }

    /// True on a bodyweight lift, whose menu offers Add weight or Bodyweight only, and on a HIIT workout's move.
    public var canSwitchLoad: Bool {
        isCircuit || Catalog.exercise(exerciseID).map { LoadMode.canSwitch($0.traits) } ?? false
    }

    /// The numbers this lift's sets log, in the table and on the keypad:
    /// lb · Reps, Time, lb · yd, m · Time, −lb · Reps.
    public var columns: SetColumns {
        let exercise = Catalog.exercise(exerciseID)
        return SetColumns(tracking: tracking, loadMode: loadMode, scale: exercise?.scale ?? .short)
    }

    /// What its sets record: the exercise's own, or a time on a lift usually counted in reps
    /// that is done for time today, as a HIIT workout's goblet squats are.
    public var tracking: Tracking {
        let usual = Catalog.exercise(exerciseID)?.tracking ?? .weightReps
        return usual.canGoForTime && isTimed ? .weightTime : usual
    }

    /// Planned or logged in seconds, with no reps.
    private var isTimed: Bool {
        (secondsMin != nil && metresMin == nil) || sets.contains { $0.input.isTimed }
    }

    /// True for a hold (a plank, a weighted hang): its check runs the hold timer.
    public var isHold: Bool {
        let columns = columns
        return columns.hasTime && !columns.hasDistance
    }
}
