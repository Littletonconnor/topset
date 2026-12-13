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
}
