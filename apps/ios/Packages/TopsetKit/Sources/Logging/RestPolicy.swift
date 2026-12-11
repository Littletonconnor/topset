import Store
import Training

/// How long to rest after a set: the lifter's setting for compound or
/// isolation work. Warm-ups get a short breather instead.
enum RestPolicy {
    static let warmupSeconds = 60

    static func seconds(after set: WorkoutSet, athlete: Athlete?) -> Int {
        if set.type == .warmup { return warmupSeconds }
        let mechanic = set.exercise.flatMap { Catalog.exercise($0.exerciseID)?.mechanic }
        switch mechanic {
        case .isolation: return athlete?.restIsolationSeconds ?? 90
        case .compound, nil: return athlete?.restCompoundSeconds ?? 150
        }
    }

    /// True when the RPE strip should ask about this set: working sets only,
    /// and only when the lifter wants to be asked.
    static func asksForRPE(after set: WorkoutSet, athlete: Athlete?) -> Bool {
        set.type != .warmup && (athlete?.rpePrompt ?? .working) == .working
    }
}
