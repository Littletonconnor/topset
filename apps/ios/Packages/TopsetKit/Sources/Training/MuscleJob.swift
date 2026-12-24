// The jobs that between them cover every muscle: a hamstring bends the knee
// and extends the hip, and one lift rarely does both. A program that leaves a
// job out trains a muscle less than its sets say. Listed most useful first,
// which is the order gaps are offered in. Ported from packages/training/src/muscleJobs.ts.

public enum MuscleJob: String, Codable, Hashable, Sendable, CaseIterable {
    case legCurl = "leg_curl"
    case hinge
    case kneeExtension = "knee_extension"
    case verticalPull = "vertical_pull"
    case row
    case upperChest = "upper_chest"
    case sideDelts = "side_delts"
    case tricepsOverhead = "triceps_overhead"
    case biceps
    case rearDelts = "rear_delts"
    case calves, abs

    /// What a job is read from: a lift's id, movement and first muscles.
    public struct Exercise: Codable, Hashable, Sendable {
        public var id: String
        public var movementPattern: String
        public var primaryMuscles: [String]

        public init(id: String, movementPattern: String, primaryMuscles: [String]) {
            self.id = id
            self.movementPattern = movementPattern
            self.primaryMuscles = primaryMuscles
        }
    }

    /// The group whose sets a lift for the job counts toward.
    public var group: MuscleGroup {
        switch self {
        case .legCurl, .hinge: .hamstrings
        case .kneeExtension: .quads
        case .verticalPull, .row: .back
        case .upperChest: .chest
        case .sideDelts, .rearDelts: .shoulders
        case .tricepsOverhead, .biceps: .arms
        case .calves: .calves
        case .abs: .core
        }
    }

    private static let legs: Set<MuscleGroup> = [.quads, .hamstrings, .glutes, .calves]

    /// Triceps lifts with the arm raised or angled back past the body, which stretch the long head.
    private static let armRaised = ["overhead", "skull-crusher", "pjr-pullover", "incline-cable-triceps"]

    /// Jobs a movement pattern does whatever its muscles.
    private static let byPattern: [String: MuscleJob] = [
        "knee_flexion": .legCurl, "hinge": .hinge, "knee_extension": .kneeExtension, "vertical_pull": .verticalPull,
        "horizontal_pull": .row, "elbow_flexion": .biceps, "calf_raise": .calves,
    ]

    /// The jobs one exercise does.
    public static func done(by exercise: Exercise) -> Set<MuscleJob> {
        let pattern = exercise.movementPattern
        var jobs = Set([byPattern[pattern]].compactMap { $0 })
        if pattern == "elbow_extension", raisesArm(exercise.id) { jobs.insert(.tricepsOverhead) }
        if pattern.hasPrefix("core_"), exercise.primaryMuscles.contains(where: { $0 == "abs" || $0 == "obliques" }) {
            jobs.insert(.abs)
        }
        // Rotator cuff work is too light to grow the rear delts.
        if pattern != "shoulder_rotation" {
            for job in [MuscleJob.upperChest, .sideDelts, .rearDelts]
            where exercise.primaryMuscles.contains(job.rawValue) {
                jobs.insert(job)
            }
        }
        return jobs
    }

    /// A lift the lifter made (cx_) doesn't say, so it counts rather than be called missing.
    private static func raisesArm(_ id: String) -> Bool {
        id.hasPrefix("cx_") || armRaised.contains { id.contains($0) }
    }

    /// The jobs none of these lifts does. A half of the body with no lifts at
    /// all was left out on purpose, so its jobs are not gaps.
    public static func gaps(_ exercises: [Exercise]) -> [MuscleJob] {
        let done = exercises.reduce(into: Set<MuscleJob>()) { $0.formUnion(Self.done(by: $1)) }
        let groups = Set(exercises.flatMap(\.primaryMuscles).compactMap { Muscle(rawValue: $0)?.group })
        let hasLegs = !groups.isDisjoint(with: legs)
        let hasUpper = !groups.subtracting(legs).subtracting([.core]).isEmpty
        return allCases.filter { !done.contains($0) && (legs.contains($0.group) ? hasLegs : hasUpper) }
    }
}
