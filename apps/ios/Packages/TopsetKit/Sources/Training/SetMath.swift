// Per-set figures, ported from packages/training/src/sets.ts.

public enum Laterality: String, Codable, Sendable {
    case bilateral
    case unilateral
}

/// What the math needs to know about an exercise.
public struct ExerciseTraits: Hashable, Sendable {
    public var tracking: Tracking
    public var loadingType: LoadingType
    public var laterality: Laterality

    public init(tracking: Tracking, loadingType: LoadingType, laterality: Laterality) {
        self.tracking = tracking
        self.loadingType = loadingType
        self.laterality = laterality
    }
}

public enum SetMath {
    /// Load × reps for one set. Warm-ups are 0. A unilateral set logged once
    /// (reps per side) counts both sides.
    public static func tonnage(_ set: SetInput, _ exercise: ExerciseTraits, bodyweightLb: Double? = nil) -> Double {
        guard set.type != .warmup, let reps = set.reps, reps > 0 else { return 0 }
        let effective = E1RM.effectiveLoad(
            set,
            tracking: exercise.tracking,
            loadingType: exercise.loadingType,
            bodyweightLb: bodyweightLb
        )
        guard case .success(let load) = effective else { return 0 }
        return load * Double(reps) * (exercise.laterality == .unilateral ? 2 : 1)
    }

    /// The heaviest non-warm-up set; ties go to more reps, then the earlier set.
    public static func topSet(
        _ sets: [SetInput],
        _ exercise: ExerciseTraits,
        bodyweightLb: Double? = nil
    ) -> (setIndex: Int, loadLb: Double, reps: Int)? {
        var best: (setIndex: Int, loadLb: Double, reps: Int)?
        for (index, set) in sets.enumerated() {
            guard set.type != .warmup, let reps = set.reps, reps > 0 else { continue }
            let effective = E1RM.effectiveLoad(
                set,
                tracking: exercise.tracking,
                loadingType: exercise.loadingType,
                bodyweightLb: bodyweightLb
            )
            guard case .success(let load) = effective else { continue }
            let better = best.map { load > $0.loadLb || (load == $0.loadLb && reps > $0.reps) } ?? true
            if better { best = (index, load, reps) }
        }
        return best
    }
}
