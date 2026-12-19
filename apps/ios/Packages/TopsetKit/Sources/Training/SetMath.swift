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
    /// RPE 7 is about three reps from failure, the usual line for a set that builds muscle.
    public static let hardSetMinRPE = 7.0

    /// A set with reps, or a timed set with time on it. 0-rep attempts did no work.
    public static func didWork(_ set: SetInput) -> Bool {
        if let reps = set.reps { return reps > 0 }
        return (set.durationS ?? 0) > 0
    }

    /// A non-warm-up set that did work at RPE ≥ 7, or with no RPE logged (an
    /// unrated work set is assumed hard rather than dropped from volume).
    public static func isHardSet(_ set: SetInput) -> Bool {
        guard set.type != .warmup, didWork(set) else { return false }
        return set.rpe.map { $0 >= hardSetMinRPE } ?? true
    }

    /// How much one mini or drop adds to Sets per muscle: two make one more set.
    public static let setPartCredit = 0.5

    /// How many hard sets one logged row is worth. Left and right logged as
    /// separate rows are half a set each, so one set per side counts once. A
    /// mini or drop is worth `setPartCredit`.
    public static func hardSetCredit(_ set: SetInput) -> Double {
        guard isHardSet(set) else { return 0 }
        let credit = set.type.isPart ? setPartCredit : 1
        return set.side == nil ? credit : credit / 2
    }

    /// Load × reps for one set. Warm-ups are 0. A unilateral set logged once
    /// (reps per side) counts both sides; a side-logged row counts its own.
    public static func tonnage(_ set: SetInput, _ exercise: ExerciseTraits, bodyweightLb: Double? = nil) -> Double {
        guard set.type != .warmup, let reps = set.reps, reps > 0 else { return 0 }
        let effective = E1RM.effectiveLoad(
            set,
            tracking: exercise.tracking,
            loadingType: exercise.loadingType,
            bodyweightLb: bodyweightLb
        )
        guard case .success(let load) = effective else { return 0 }
        let bothSides = exercise.laterality == .unilateral && set.side == nil
        return load * Double(reps) * (bothSides ? 2 : 1)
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
