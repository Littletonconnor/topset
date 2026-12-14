import Training

extension WorkoutExercise {
    /// How this lift's weight is logged today: the weight, the weight added
    /// to bodyweight, or reps alone.
    public var loadMode: LoadMode {
        guard let exercise = Catalog.exercise(exerciseID) else { return .weight }
        return LoadMode.of(
            exercise.traits,
            chosen: chosenLoadMode,
            loaded: sets.contains { ($0.loadLb ?? 0) > 0 },
            isNew: lastTime == nil
        )
    }

    /// True on a bodyweight lift, whose menu offers Add weight or Bodyweight only.
    public var canSwitchLoad: Bool {
        Catalog.exercise(exerciseID).map { LoadMode.canSwitch($0.traits) } ?? false
    }

    /// The numbers this lift's sets log, in the table and on the keypad:
    /// lb · Reps, Time, lb · yd, m · Time, −lb · Reps.
    public var columns: SetColumns {
        Catalog.exercise(exerciseID)?.columns(loadMode) ?? SetColumns(tracking: .weightReps, loadMode: loadMode)
    }

    /// True for a hold (a plank, a weighted hang): its check runs the hold timer.
    public var isHold: Bool {
        let columns = columns
        return columns.hasTime && !columns.hasDistance
    }
}
