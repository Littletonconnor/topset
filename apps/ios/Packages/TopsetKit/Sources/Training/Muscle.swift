// Muscles, the groups they roll up into, and what a set is worth to each.
// Ported from packages/training/src/muscles.ts.

/// The catalog's 25 muscles, in the catalog's order.
public enum Muscle: String, Codable, Sendable, CaseIterable {
    case abductors, abs, adductors, biceps, brachialis, calves, cardio, chest, forearms
    case frontDelts = "front_delts"
    case glutes, hamstrings
    case hipFlexors = "hip_flexors"
    case lats
    case lowerBack = "lower_back"
    case neck, obliques, quads
    case rearDelts = "rear_delts"
    case sideDelts = "side_delts"
    case tibialis, traps, triceps
    case upperBack = "upper_back"
    case upperChest = "upper_chest"

    /// The group it rolls up into. Neck and cardio count per muscle only.
    public var group: MuscleGroup? {
        switch self {
        case .chest, .upperChest: .chest
        case .lats, .upperBack, .traps, .lowerBack: .back
        case .frontDelts, .sideDelts, .rearDelts: .shoulders
        case .quads: .quads
        case .hamstrings: .hamstrings
        case .glutes, .abductors, .adductors: .glutes
        case .biceps, .brachialis, .triceps, .forearms: .arms
        case .calves, .tibialis: .calves
        case .abs, .obliques, .hipFlexors: .core
        case .neck, .cardio: nil
        }
    }
}

/// The groups get_training_summary reports with volume_by "group", in order.
public enum MuscleGroup: String, Codable, Sendable, CaseIterable {
    case chest, back, shoulders, quads, hamstrings, glutes, arms, calves, core

    /// The lift that stands for the group in pictures.
    public var liftID: String {
        switch self {
        case .chest: "barbell-bench-press"
        case .back: "barbell-row"
        case .shoulders: "overhead-press"
        case .quads: "back-squat"
        case .hamstrings: "deadlift"
        case .glutes: "hip-thrust"
        case .arms: "dumbbell-curl"
        case .calves: "standing-calf-raise"
        case .core: "plank"
        }
    }
}

/// What one hard set of an exercise is worth to each muscle and group.
public struct MuscleCredits: Sendable {
    public static let primary = 1.0
    public static let secondary = 0.5

    /// In first-seen order: secondaries, then primaries.
    public let muscles: [(Muscle, Double)]
    public let groups: [(MuscleGroup, Double)]

    /// Primary = 1, secondary = 0.5. A group takes its best muscle, not the
    /// sum, so an incline press (upper chest 1, chest 0.5) is 1 chest set.
    public init(_ exercise: ExerciseInput) {
        var muscles: [(Muscle, Double)] = []
        func add(_ names: [String], _ credit: Double) {
            for name in names {
                guard let muscle = Muscle(rawValue: name) else { continue }
                if let index = muscles.firstIndex(where: { $0.0 == muscle }) {
                    muscles[index].1 = max(muscles[index].1, credit)
                } else {
                    muscles.append((muscle, credit))
                }
            }
        }
        add(exercise.secondaryMuscles, Self.secondary)
        add(exercise.primaryMuscles, Self.primary)
        var groups: [(MuscleGroup, Double)] = []
        for (muscle, credit) in muscles {
            guard let group = muscle.group else { continue }
            if let index = groups.firstIndex(where: { $0.0 == group }) {
                groups[index].1 = max(groups[index].1, credit)
            } else {
                groups.append((group, credit))
            }
        }
        self.muscles = muscles
        self.groups = groups
    }

}
