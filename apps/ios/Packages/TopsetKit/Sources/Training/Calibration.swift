// How sure Topset is of a lift's strength: an e1RM, its spread (a relative
// standard deviation: 0.10 means about ±10%), where the first guess came
// from, and how many sets back it up. Rebuilt from the logged sets every
// time, so two devices always agree and nothing is stored. Ported from
// packages/training/src/calibration/; the shared fixture calibration.json
// runs in both.

public enum CalibrationState: String, Codable, Sendable {
    case finding
    case settling
    case calibrated
}

public enum CalibrationSource: String, Codable, Sendable {
    case history
    case related
    case bodyweight
    case floor
}

public struct Calibration: Codable, Hashable, Sendable {
    public var state: CalibrationState
    public var source: CalibrationSource
    /// The logged lift the first guess came from, for source `related`.
    public var fromExerciseId: String?
    public var e1rmLb: Double
    public var spread: Double
    public var qualifyingSets: Int
    public var sessions: Int
}

public struct CalibrationExercise: Codable, Hashable, Sendable {
    public var id: String
    public var loadingType: LoadingType
    public var tracking: Tracking
    public var mechanic: Mechanic
    public var movementPattern: String

    public init(id: String, loadingType: LoadingType, tracking: Tracking, mechanic: Mechanic, movementPattern: String) {
        self.id = id
        self.loadingType = loadingType
        self.tracking = tracking
        self.mechanic = mechanic
        self.movementPattern = movementPattern
    }
}

public struct CalibrationLifter: Codable, Hashable, Sendable {
    public var experience: Experience
    public var sex: String?
    public var bodyweightLb: Double?
    /// Sessions, on any lift, with a set at RPE 9 or 10: practice at rating effort.
    public var nearFailureSessions: Int

    public init(experience: Experience, sex: String?, bodyweightLb: Double?, nearFailureSessions: Int) {
        self.experience = experience
        self.sex = sex
        self.bodyweightLb = bodyweightLb
        self.nearFailureSessions = nearFailureSessions
    }
}

/// Who is lifting and on what day: what every calibration reads besides the lift's own sessions.
public struct CalibrationContext: Hashable, Sendable {
    public var lifter: CalibrationLifter
    /// Today, as a local "YYYY-MM-DD" date.
    public var asOf: String

    public init(lifter: CalibrationLifter, asOf: String) {
        self.lifter = lifter
        self.asOf = asOf
    }
}

public enum Calibrate {
    public static let spreadFinding = 0.2
    public static let spreadCalibrated = 0.06
    static let setNoise = 0.085
    static let weeklyNoise = 0.01
    static let layoffFreeDays = 28
    static let maxLayoffDrop = 0.2
    static let maxReps = 20
    /// Past this many reps the e1RM formula drifts further: the reading is noisier still.
    static let highReps = 15
    /// A rating this low or lower is "4 or more reps left": read as 4, the least it means.
    static let openEndedRpe = 6.0

    struct Estimate {
        var e1rmLb: Double
        var variance: Double
    }

    /// The lifter's lean toward calling sets harder than they were, in reps, and its doubt.
    public static func rirBias(_ lifter: CalibrationLifter) -> (reps: Double, sd: Double) {
        let learned = 1 - Double(min(lifter.nearFailureSessions, 6)) / 12
        let base: (Double, Double) =
            switch lifter.experience {
            case .new: (1, 2)
            case .intermediate: (0.5, 1)
            case .advanced: (0, 0.7)
            }
        return (base.0 * learned, base.1 * learned)
    }

    /// A lift's calibration from its own sessions (most recent first),
    /// starting from the best first guess. `related` gives another lift's
    /// calibration, or nil when Topset has never seen it.
    public static func calibrate(
        _ exercise: CalibrationExercise,
        history: [Exposure],
        context: CalibrationContext,
        related: (String) -> Calibration? = { _ in nil }
    ) -> Calibration {
        let lifter = context.lifter
        let start = prior(exercise, lifter: lifter, related: related)
        var est = start.estimate
        var source = start.source
        var qualifying = 0
        var sessions = 0
        var last: String?
        for exposure in history.reversed() {
            guard !exposure.deload,
                let seen = observe(exposure.sets, exercise: exercise, lifter: lifter)
            else { continue }
            if let last { age(&est, days: LocalDay.daysBetween(last, exposure.localDate)) }
            let gain = est.variance / (est.variance + seen.noise * seen.noise)
            est.e1rmLb += gain * (seen.e1rmLb - est.e1rmLb)
            est.variance *= 1 - gain
            qualifying += seen.count
            sessions += 1
            source = .history
            last = exposure.localDate
        }
        if let last { age(&est, days: LocalDay.daysBetween(last, context.asOf)) }
        let spread = est.variance.squareRoot()
        return Calibration(
            state: state(spread, qualifying: qualifying, sessions: sessions),
            source: source,
            fromExerciseId: source == .related ? start.from : nil,
            e1rmLb: roundHalfUp(est.e1rmLb),
            spread: roundHalfUp(spread * 1000) / 1000,
            qualifyingSets: qualifying,
            sessions: sessions
        )
    }

    private static func prior(
        _ exercise: CalibrationExercise,
        lifter: CalibrationLifter,
        related: (String) -> Calibration?
    ) -> (estimate: Estimate, source: CalibrationSource, from: String?) {
        if let ratio = CalibrationPriors.liftRatios[exercise.id], let base = related(ratio.from),
            base.source == .history || base.source == .related
        {
            let spread = (base.spread * base.spread + ratio.spread * ratio.spread).squareRoot()
            let guess = base.e1rmLb * ratio.value(sex: lifter.sex)
            return (Estimate(e1rmLb: guess, variance: spread * spread), .related, ratio.from)
        }
        if let multiple = CalibrationPriors.bodyweightRatio(
            id: exercise.id, experience: lifter.experience, sex: lifter.sex),
            let bodyweight = lifter.bodyweightLb, bodyweight > 0
        {
            let noSex = lifter.sex == nil || lifter.sex == "other"
            let spread = noSex ? CalibrationPriors.bodyweightSpreadNoSex : CalibrationPriors.bodyweightSpread
            return (Estimate(e1rmLb: bodyweight * multiple, variance: spread * spread), .bodyweight, nil)
        }
        let floor = CalibrationPriors.floor(
            id: exercise.id, loadingType: exercise.loadingType, movementPattern: exercise.movementPattern)
        let spread = CalibrationPriors.floorSpread
        return (Estimate(e1rmLb: floor, variance: spread * spread), .floor, nil)
    }

    /// Time away: a little doubt every week, and after four weeks a lighter, wider estimate.
    private static func age(_ est: inout Estimate, days: Int) {
        let weeks = Double(days) / 7
        est.variance += weeklyNoise * weeklyNoise * weeks
        guard days > layoffFreeDays else { return }
        let off = weeks - Double(layoffFreeDays) / 7
        est.e1rmLb *= 1 - min(0.01 * off, maxLayoffDrop)
        let floor = min(0.05 + 0.01 * weeks, 0.15)
        est.variance = max(est.variance, floor * floor)
    }

    private static func state(_ spread: Double, qualifying: Int, sessions: Int) -> CalibrationState {
        if spread >= spreadFinding { return .finding }
        return spread <= spreadCalibrated && qualifying >= 3 && sessions >= 2 ? .calibrated : .settling
    }

    private static func noise(_ exercise: CalibrationExercise, reps: Int, assumed: Bool) -> Double {
        let lowerMachine =
            exercise.loadingType == .machine && ["squat", "hinge", "lunge"].contains(exercise.movementPattern)
        var mult = exercise.mechanic == .isolation || exercise.loadingType == .dumbbell ? 1.5 : 1
        if lowerMachine || reps >= 11 || assumed { mult = 2 }
        if reps > highReps { mult = 3 }
        return setNoise * mult
    }

    /// A working set of 1–20 reps with a load, or nil.
    private static func qualifyingLoad(
        _ set: SetInput,
        exercise: CalibrationExercise,
        lifter: CalibrationLifter
    ) -> Double? {
        guard set.type == .working || set.type == .failure else { return nil }
        let reps = set.reps ?? 0
        guard reps >= 1, reps <= maxReps else { return nil }
        let load = E1RM.effectiveLoad(
            set, tracking: exercise.tracking, loadingType: exercise.loadingType, bodyweightLb: lifter.bodyweightLb)
        return try? load.get()
    }

    /// The session's best qualifying set as an e1RM, with its noise, and how many sets qualified.
    static func observe(
        _ sets: [SetInput],
        exercise: CalibrationExercise,
        lifter: CalibrationLifter
    ) -> (e1rmLb: Double, noise: Double, count: Int)? {
        let bias = rirBias(lifter)
        var best: (e1rmLb: Double, noise: Double)?
        var count = 0
        for set in sets {
            guard let load = qualifyingLoad(set, exercise: exercise, lifter: lifter) else { continue }
            count += 1
            let reps = set.reps ?? 0
            // RPE 6 or lower is "4 or more left": read as 4, as noisy as an unrated set.
            let open = set.rpe.map { $0 <= openEndedRpe } ?? false
            let rir = open ? 10 - openEndedRpe : set.rpe.map { 10 - $0 + bias.reps } ?? 0
            let estimate = load * (1 + (Double(reps) + rir) / 30)
            let base = noise(exercise, reps: reps, assumed: set.rpe == nil || open)
            let doubt = 0.04 * bias.sd
            let total = (base * base + doubt * doubt).squareRoot()
            if best == nil || estimate > (best?.e1rmLb ?? 0) { best = (estimate, total) }
        }
        guard let best else { return nil }
        return (best.e1rmLb, best.noise, count)
    }
}
