/// Estimated one-rep max, ported from packages/training/src/e1rm.ts. Both
/// implementations run the same fixtures and must agree to the pound.
public enum E1RM {
    /// Past this many reps-to-failure, rep-based estimates stop being trustworthy.
    public static let maxRepsToFailure = 12.0

    /// Why a set has no estimate.
    public enum Skip: String, Codable, Sendable, Error {
        case warmup
        case notLoadBased = "not_load_based"
        case missingReps = "missing_reps"
        case zeroReps = "zero_reps"
        case missingLoad = "missing_load"
        case needsBodyweight = "needs_bodyweight"
        case invalidRpe = "invalid_rpe"
        case tooManyReps = "too_many_reps"
    }

    /// An estimate and what it was built from.
    public struct Estimate: Hashable, Sendable {
        public let e1rmLb: Double
        /// The load the estimate used: bodyweight ± load for BW+ and assisted sets.
        public let loadLb: Double
        public let reps: Int
        public let rir: Double
        /// True when the set had no RPE, so RIR 0 (a set to failure) was assumed.
        public let rpeAssumed: Bool
    }

    /// Epley with reps in reserve: load × (1 + (reps + RIR) / 30), rounded to
    /// whole pounds, half up. Done in integers (quarter pounds, half reps) so
    /// Swift and TypeScript round identically: 185 × 8 @ 9 is exactly 240.5
    /// and always becomes 241. A true single (reps + RIR = 1) is the load.
    public static func epley(loadLb: Double, reps: Int, rir: Double) -> Double {
        let quarterLb = Int(roundHalfUp(loadLb * 4))
        let halfRir = Int(roundHalfUp(rir * 2))
        let repsToFailureX2 = 2 * reps + halfRir
        if repsToFailureX2 <= 2 { return roundHalfUp(Double(quarterLb) / 4) }
        let numerator = quarterLb * (60 + repsToFailureX2)
        let denominator = 240
        return Double((2 * numerator + denominator) / (2 * denominator))
    }

    /// The load that counts for e1RM and tonnage, or why there is none.
    /// BW+ lifts add the logged load to bodyweight; assisted lifts subtract it.
    public static func effectiveLoad(
        _ set: SetInput,
        tracking: Tracking,
        loadingType: LoadingType,
        bodyweightLb: Double?
    ) -> Result<Double, Skip> {
        switch tracking {
        case .reps:
            return bodyweightPlus(set, bodyweightLb)
        case .weightReps:
            if loadingType == .bodyweight { return bodyweightPlus(set, bodyweightLb) }
            guard let load = set.loadLb else { return .failure(.missingLoad) }
            return .success(load)
        case .assistedReps:
            guard let bodyweightLb else { return .failure(.needsBodyweight) }
            let load = bodyweightLb - (set.loadLb ?? 0)
            return load > 0 ? .success(load) : .failure(.missingLoad)
        case .time, .weightTime, .weightDistance, .distanceTime:
            return .failure(.notLoadBased)
        }
    }

    private static func bodyweightPlus(_ set: SetInput, _ bodyweightLb: Double?) -> Result<Double, Skip> {
        guard let bodyweightLb else { return .failure(.needsBodyweight) }
        return .success(bodyweightLb + (set.loadLb ?? 0))
    }

    /// The estimate for one logged set, or why it has none. Warm-ups never count.
    public static func estimate(
        _ set: SetInput,
        tracking: Tracking,
        loadingType: LoadingType,
        bodyweightLb: Double? = nil
    ) -> Result<Estimate, Skip> {
        if set.type == .warmup { return .failure(.warmup) }
        let load: Double
        switch effectiveLoad(set, tracking: tracking, loadingType: loadingType, bodyweightLb: bodyweightLb) {
        case .success(let value): load = value
        case .failure(let skip): return .failure(skip)
        }
        guard let reps = set.reps else { return .failure(.missingReps) }
        guard reps > 0 else { return .failure(.zeroReps) }
        if let rpe = set.rpe, !RPE.isValid(rpe) { return .failure(.invalidRpe) }
        let rir = set.rpe.map(RPE.repsInReserve) ?? 0
        if Double(reps) + rir > maxRepsToFailure { return .failure(.tooManyReps) }
        let e1rm = epley(loadLb: load, reps: reps, rir: rir)
        return .success(Estimate(e1rmLb: e1rm, loadLb: load, reps: reps, rir: rir, rpeAssumed: set.rpe == nil))
    }

    /// The best estimate among sets: a session's e1RM is its best set, not an average.
    public static func best(
        _ sets: [SetInput],
        tracking: Tracking,
        loadingType: LoadingType,
        bodyweightLb: Double? = nil
    ) -> (e1rmLb: Double, setIndex: Int)? {
        var best: (e1rmLb: Double, setIndex: Int)?
        for (index, set) in sets.enumerated() {
            let result = estimate(set, tracking: tracking, loadingType: loadingType, bodyweightLb: bodyweightLb)
            guard case .success(let estimate) = result else { continue }
            if best.map({ estimate.e1rmLb > $0.e1rmLb }) ?? true {
                best = (estimate.e1rmLb, index)
            }
        }
        return best
    }

    /// The inverse of `epley`: the load that lands `reps` at `rir` for an
    /// e1RM. Not snapped to plates; see `Loads.snap`.
    public static func loadForReps(e1rmLb: Double, reps: Int, rir: Double) -> Double {
        let repsToFailure = Double(reps) + rir
        if repsToFailure <= 1 { return e1rmLb }
        return (e1rmLb * 30) / (30 + repsToFailure)
    }
}
