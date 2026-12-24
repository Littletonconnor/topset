// One lift's history as exposures: each completed session that trained it,
// with that day's best e1RM, top set, tonnage, hard sets and PRs. Ported from
// packages/training/src/exposures.ts.

/// A non-warm-up set with reps and a load the math can use (bodyweight applied).
public struct WorkSet: Codable, Hashable, Sendable {
    public var loadLb: Double
    public var reps: Int
    public var rpe: Double?

    public init(loadLb: Double, reps: Int, rpe: Double? = nil) {
        self.loadLb = loadLb
        self.reps = reps
        self.rpe = rpe
    }

    /// "315 × 5 @ 8".
    public var display: String { HouseText.set(loadLb: loadLb, reps: reps, rpe: rpe) }

    /// Heavier, or as heavy with more reps.
    func isHeavier(than other: WorkSet?) -> Bool {
        guard let other else { return true }
        return loadLb > other.loadLb || (loadLb == other.loadLb && reps > other.reps)
    }
}

public struct LiftExposure: Hashable, Sendable {
    public var exerciseId: String
    public var localDate: String
    public var weekOf: String
    /// The day's best e1RM and the set it came from; nil when no set qualifies.
    public var e1rmLb: Double?
    public var e1rmSet: WorkSet?
    /// Heaviest work set; ties go to more reps, then the earlier set.
    public var topSet: WorkSet?
    public var tonnageLb: Double
    public var hardSets: Double
    public var sets: [WorkSet]
    /// Work sets with no RPE, so their e1RM assumed a set to failure.
    public var unratedSets: Int
    /// Against every earlier exposure. The first exposure never has PRs.
    public var prs: [PRHit]
}

/// Every lift's exposures, oldest first, in the order lifts first appear.
public struct LiftHistory: Sendable {
    public private(set) var order: [String] = []
    public private(set) var byExercise: [String: [LiftExposure]] = [:]

    public subscript(_ exerciseId: String) -> [LiftExposure] { byExercise[exerciseId] ?? [] }

    public var lifts: [[LiftExposure]] { order.map { self[$0] } }

    /// Sessions on the same day keep their input order. Exercises missing from
    /// the catalog are left out (weekly volume reports them).
    public init(_ sessions: [SessionInput], catalog: ExerciseCatalog) {
        let ordered = sessions.filter(\.isCounted).enumerated().sorted {
            $0.element.localDate == $1.element.localDate
                ? $0.offset < $1.offset : $0.element.localDate < $1.element.localDate
        }.map(\.element)
        var bests: [String: RunningBests] = [:]
        for session in ordered {
            let weekOf = LocalDay.weekStart(session.localDate)
            for (exerciseId, sets) in Self.setsByExercise(session) {
                guard let exercise = catalog[exerciseId] else { continue }
                var exposure = Self.measure(sets, exercise, bodyweightLb: session.bodyweightLb)
                exposure.exerciseId = exerciseId
                exposure.localDate = session.localDate
                exposure.weekOf = weekOf
                var running = bests[exerciseId] ?? RunningBests()
                exposure.prs = running.detect(
                    RunningBests.Day(
                        e1rmLb: exposure.e1rmLb, topLoadLb: exposure.topSet?.loadLb,
                        sets: exposure.sets, tonnageLb: exposure.tonnageLb))
                bests[exerciseId] = running
                if byExercise[exerciseId] == nil { order.append(exerciseId) }
                byExercise[exerciseId, default: []].append(exposure)
            }
        }
    }

    /// A session's sets per exercise, merged when an exercise appears twice.
    private static func setsByExercise(_ session: SessionInput) -> [(String, [SetInput])] {
        var result: [(String, [SetInput])] = []
        for entry in session.exercises {
            if let index = result.firstIndex(where: { $0.0 == entry.exerciseId }) {
                result[index].1 += entry.sets
            } else {
                result.append((entry.exerciseId, entry.sets))
            }
        }
        return result
    }

    private static func measure(_ sets: [SetInput], _ exercise: ExerciseInput, bodyweightLb: Double?) -> LiftExposure {
        var exposure = LiftExposure(
            exerciseId: "", localDate: "", weekOf: "", e1rmLb: nil, e1rmSet: nil, topSet: nil,
            tonnageLb: 0, hardSets: 0, sets: [], unratedSets: 0, prs: [])
        var tonnage = 0.0
        for set in sets {
            exposure.hardSets += SetMath.hardSetCredit(set)
            tonnage += SetMath.tonnage(set, exercise.traits, bodyweightLb: bodyweightLb)
            guard set.type != .warmup, let reps = set.reps, reps > 0,
                case .success(let load) = E1RM.effectiveLoad(
                    set, tracking: exercise.tracking, loadingType: exercise.loadingType, bodyweightLb: bodyweightLb)
            else { continue }
            let work = WorkSet(loadLb: load, reps: reps, rpe: set.rpe)
            exposure.sets.append(work)
            if set.rpe == nil { exposure.unratedSets += 1 }
            if work.isHeavier(than: exposure.topSet) { exposure.topSet = work }
            let estimate = E1RM.estimate(
                set, tracking: exercise.tracking, loadingType: exercise.loadingType, bodyweightLb: bodyweightLb)
            if case .success(let best) = estimate, exposure.e1rmLb.map({ best.e1rmLb > $0 }) ?? true {
                exposure.e1rmLb = best.e1rmLb
                exposure.e1rmSet = work
            }
        }
        exposure.tonnageLb = roundHalfUp(tonnage)
        return exposure
    }
}

extension [LiftExposure] {
    /// Exposures from `from` to `to`, inclusive local dates.
    public func within(_ from: String, _ to: String) -> [LiftExposure] {
        filter { $0.localDate >= from && $0.localDate <= to }
    }
}
