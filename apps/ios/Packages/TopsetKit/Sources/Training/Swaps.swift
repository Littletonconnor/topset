// Swaps that keep the stimulus, ported from packages/training/src/swaps.ts
// and constraintAreas.ts: other lifts for the same muscle, ranked so the
// first trains it most like the lift it replaces, fits the gym and the
// lifter's constraints, and starts near its weight. Shared fixture: swaps.json.

public enum Swaps {
    /// Lifts that load their muscle at long lengths.
    public static let longLength: Set<String> = [
        "seated-leg-curl", "overhead-cable-triceps-extension", "overhead-dumbbell-triceps-extension",
        "incline-dumbbell-curl", "bayesian-cable-curl", "romanian-deadlift", "dumbbell-romanian-deadlift",
        "stiff-leg-deadlift", "bulgarian-split-squat", "front-foot-elevated-split-squat", "cable-fly", "dumbbell-fly",
        "deficit-push-up", "standing-calf-raise", "reverse-nordic", "sissy-squat",
    ]

    static let byReps: Set<String> = ["weight_reps", "reps", "assisted_reps"]
    static let always: Set<String> = ["bodyweight"]
    static let sameMuscle = 8
    static let samePattern = 4
    static let doneBefore = 2
    static let long = 1
    static let sameLoading = 1

    /// A lift as swaps read it.
    public struct Exercise: Codable, Hashable, Sendable {
        public var id: String
        public var movementPattern: String
        public var primaryMuscles: [String]
        public var equipment: [String]
        public var loadingType: String
        public var tracking: String

        public init(
            id: String, movementPattern: String, primaryMuscles: [String], equipment: [String], loadingType: String,
            tracking: String
        ) {
            self.id = id
            self.movementPattern = movementPattern
            self.primaryMuscles = primaryMuscles
            self.equipment = equipment
            self.loadingType = loadingType
            self.tracking = tracking
        }
    }

    /// One lift to swap in, with its score and why.
    public struct Candidate: Codable, Hashable, Sendable {
        public var id: String
        public var score: Int
        /// House voice, at most 80 characters.
        public var because: String
    }

    /// Where a swap may come from: the gym's equipment (nil is any gym), the
    /// patterns the lifter's constraints avoid, and the lifts they have logged.
    public struct Limits: Hashable, Sendable {
        public var equipment: [String]?
        public var avoidPatterns: [String]
        public var logged: Set<String>
        public var limit: Int

        public init(equipment: [String]? = nil, avoidPatterns: [String] = [], logged: Set<String> = [], limit: Int = 12)
        {
            self.equipment = equipment
            self.avoidPatterns = avoidPatterns
            self.logged = logged
            self.limit = limit
        }
    }

    private static func mainGroup(_ exercise: Exercise) -> String? {
        guard let main = exercise.primaryMuscles.first else { return nil }
        guard let muscle = Muscle(rawValue: main) else { return main }
        return muscle.group?.rawValue ?? main
    }

    private static func fits(_ candidate: Exercise, _ exercise: Exercise, _ limits: Limits) -> Bool {
        let tracked =
            candidate.tracking == exercise.tracking
            || (byReps.contains(candidate.tracking) && byReps.contains(exercise.tracking))
        let inGym =
            limits.equipment.map { owned in candidate.equipment.allSatisfy { always.contains($0) || owned.contains($0) }
            }
            ?? true
        guard let group = mainGroup(candidate) else { return false }
        return candidate.id != exercise.id && tracked && group == mainGroup(exercise)
            && !limits.avoidPatterns.contains(candidate.movementPattern) && inGym
    }

    private static func because(sameMuscle: Bool, samePattern: Bool, done: Bool, long: Bool) -> String {
        var lead = "Same muscle group"
        if sameMuscle { lead = samePattern ? "Same muscle and movement" : "Same main muscle" }
        let tail = [done ? "done before" : nil, long ? "loads the muscle long" : nil].compactMap { $0 }
        return clip(([lead] + tail).joined(separator: ", ") + ".")
    }

    /// Lifts to swap in, best first: the same main muscle group, tracked the
    /// same way (weight and reps, reps or assisted reps), in the gym and clear
    /// of the constraints. Ranked by the same main muscle, then movement, then
    /// lifts done before, then long-length lifts, then the same kind of load;
    /// ties keep catalog order.
    public static func candidates(for exercise: Exercise, in catalog: [Exercise], limits: Limits = Limits())
        -> [Candidate]
    {
        let main = exercise.primaryMuscles.first
        var scored: [(candidate: Candidate, index: Int)] = []
        for (index, candidate) in catalog.enumerated() where fits(candidate, exercise, limits) {
            let sameMuscle = candidate.primaryMuscles.first == main
            let samePattern = candidate.movementPattern == exercise.movementPattern
            let done = limits.logged.contains(candidate.id)
            let isLong = longLength.contains(candidate.id)
            let score =
                (sameMuscle ? Self.sameMuscle : 0) + (samePattern ? Self.samePattern : 0) + (done ? doneBefore : 0)
                + (isLong ? long : 0) + (candidate.loadingType == exercise.loadingType ? sameLoading : 0)
            let text = because(sameMuscle: sameMuscle, samePattern: samePattern, done: done, long: isLong)
            scored.append((Candidate(id: candidate.id, score: score, because: text), index))
        }
        return scored.sorted {
            $0.candidate.score == $1.candidate.score ? $0.index < $1.index : $0.candidate.score > $1.candidate.score
        }
        .prefix(limits.limit).map(\.candidate)
    }

    /// The swapped-in lift's first e1RM from the one it replaces, when the
    /// two are related in `liftRatios` (one from the other, or both from the
    /// same lift); nil when they aren't. Whole pounds.
    public static func firstE1rm(from id: String, e1rmLb: Double, to toID: String, sex: String?) -> Double? {
        let to = CalibrationPriors.liftRatios[toID]
        let from = CalibrationPriors.liftRatios[id]
        var factor: Double?
        if let to, to.from == id {
            factor = to.value(sex: sex)
        } else if let from, from.from == toID {
            factor = 1 / from.value(sex: sex)
        } else if let to, let from, to.from == from.from {
            factor = to.value(sex: sex) / from.value(sex: sex)
        }
        guard let factor, e1rmLb > 0 else { return nil }
        return (e1rmLb * factor).rounded()
    }

    /// A body area a lifter's constraint can name, and the patterns that load it.
    public struct Area: Sendable {
        public let words: [String]
        public let patterns: [String]
    }

    public static let areas: [Area] = [
        Area(words: ["shoulder", "delt", "rotator"], patterns: ["vertical_push", "upright_row", "dip", "olympic"]),
        Area(words: ["knee", "patell", "acl", "menisc"], patterns: ["squat", "lunge", "knee_extension"]),
        Area(words: ["low back", "lower back", "lumbar", "spine", "disc"], patterns: ["hinge", "olympic"]),
        Area(words: ["elbow", "tricep"], patterns: ["elbow_extension", "dip"]),
        Area(words: ["wrist", "forearm"], patterns: ["wrist", "grip"]),
        Area(words: ["hip", "groin"], patterns: ["hip_adduction", "hip_abduction", "lunge"]),
        Area(words: ["neck"], patterns: ["neck", "shrug"]),
    ]

    /// Every movement pattern the lifter's constraints (area and note) point away from, sorted.
    public static func avoidedPatterns(_ constraints: [(area: String, note: String)]) -> [String] {
        let patterns = constraints.flatMap { constraint -> [String] in
            let text = "\(constraint.area) \(constraint.note)".lowercased()
            return areas.first { area in area.words.contains { text.contains($0) } }?.patterns ?? []
        }
        return Array(Set(patterns)).sorted()
    }
}
