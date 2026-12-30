import Training

/// The warm-up sets Topset fills in before a lift's first working set. The
/// sets come from the training math (`WarmUps`); this reads what it needs
/// from the catalog and the workout: the lift's kit, whether it is pulled
/// from the floor, and whether earlier lifts today already worked its muscles.
public enum WarmUpPlan {
    public typealias Step = WarmUps.Set

    /// The lift's first working set and how ready the lifter is for it.
    public struct Work: Sendable {
        public var loadLb: Double
        public var reps: Int
        /// Earlier lifts today already worked every main muscle group of it.
        public var warm: Bool
        /// The lift has no settled history yet: it always gets a feeler set.
        public var calibrating: Bool

        public init(loadLb: Double, reps: Int, warm: Bool, calibrating: Bool) {
            self.loadLb = loadLb
            self.reps = reps
            self.warm = warm
            self.calibrating = calibrating
        }
    }

    /// The warm-ups before `work` on `exercise`, lightest first.
    public static func steps(
        _ exercise: CatalogExercise, before work: Work, gym: GymInput = WeightUnit.current.standardGym
    ) -> [Step] {
        let floor = WarmUps.startsFromFloor(
            id: exercise.id, movementPattern: exercise.movementPattern ?? "", loadingType: exercise.loadingType)
        let input = WarmUps.Input(
            workingLb: work.loadLb, reps: work.reps, loadingType: exercise.loadingType, tracking: exercise.tracking,
            mechanic: exercise.mechanic, fromFloor: floor, warm: work.warm, calibrating: work.calibrating)
        return WarmUps.sets(input, gym: gym.forLift(exercise))
    }

    /// True when lifts before it today mainly worked every muscle group
    /// (chest, back, shoulders…) that `exercise` mainly works.
    public static func isWarm(_ exercise: CatalogExercise, after earlier: [CatalogExercise]) -> Bool {
        let groups = mainGroups(exercise)
        guard !groups.isEmpty else { return false }
        let done = earlier.reduce(into: Set<MuscleGroup>()) { $0.formUnion(mainGroups($1)) }
        return groups.isSubset(of: done)
    }

    private static func mainGroups(_ exercise: CatalogExercise) -> Set<MuscleGroup> {
        Set(exercise.primaryMuscles.compactMap { Muscle(rawValue: $0)?.group })
    }
}
