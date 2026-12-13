import Training

/// The warm-up sets Topset fills in before a lift's first working set, ramping
/// to its weight. A first lift for its muscles gets a full ramp: a barbell
/// starts on the empty bar, then about half, 70% and 85% of the working
/// weight; other kit ramps from half. A lift after another that trained the
/// same muscles is already warm: a compound gets one lighter set, an
/// isolation none. Bodyweight and timed work get none. Every load snaps down
/// to what the gym can load.
public enum WarmUpPlan {
    public struct Step: Equatable, Sendable {
        public let loadLb: Double
        public let reps: Int
    }

    /// The ramp to `workingLb` for `exercise`. `warm` is true when an earlier
    /// lift in the workout already worked one of its main muscles.
    public static func steps(
        workingLb: Double, exercise: CatalogExercise, warm: Bool, gym: GymInput = WeightUnit.current.standardGym
    ) -> [Step] {
        guard exercise.tracking == .weightReps, workingLb > 0 else { return [] }
        let loading = exercise.loadingType
        guard [.barbell, .dumbbell, .machine, .cable].contains(loading) else { return [] }
        let ramp: [(share: Double, reps: Int)]
        switch (exercise.mechanic, warm) {
        case (.isolation, true): return []
        case (.isolation, false): ramp = [(0.5, 10)]
        case (.compound, true): ramp = [(0.6, 8)]
        case (.compound, false): ramp = loading == .barbell ? [(0.5, 5), (0.7, 3), (0.85, 1)] : [(0.5, 8), (0.75, 3)]
        }
        var steps: [Step] = []
        if loading == .barbell, !warm, workingLb > gym.barLb { steps.append(Step(loadLb: gym.barLb, reps: 10)) }
        for (share, reps) in ramp {
            let load = Loads.snap(workingLb * share, loadingType: loading, gym: gym, mode: .down)
            // A step no lighter than the one before, or as heavy as the work, adds nothing.
            guard load > 0, workingLb > load, load > (steps.last?.loadLb ?? 0) else { continue }
            steps.append(Step(loadLb: load, reps: reps))
        }
        return steps
    }

    /// True when a lift before it today mainly worked the same muscle group
    /// (chest, back, shoulders…) as `exercise`.
    public static func isWarm(_ exercise: CatalogExercise, after earlier: [CatalogExercise]) -> Bool {
        let groups = mainGroups(exercise)
        return earlier.contains { !groups.isDisjoint(with: mainGroups($0)) }
    }

    private static func mainGroups(_ exercise: CatalogExercise) -> Set<MuscleGroup> {
        Set(exercise.primaryMuscles.compactMap { Muscle(rawValue: $0)?.group })
    }
}
