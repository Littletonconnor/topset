// Session and exercise inputs, ported from packages/training/src/types.ts.

/// The parts of a catalog exercise the math reads.
public struct ExerciseInput: Codable, Hashable, Sendable {
    public var id: String
    public var primaryMuscles: [String]
    public var secondaryMuscles: [String]
    public var loadingType: LoadingType
    public var laterality: Laterality
    public var tracking: Tracking

    public init(
        id: String,
        primaryMuscles: [String],
        secondaryMuscles: [String],
        loadingType: LoadingType,
        laterality: Laterality,
        tracking: Tracking
    ) {
        self.id = id
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.loadingType = loadingType
        self.laterality = laterality
        self.tracking = tracking
    }

    public var traits: ExerciseTraits {
        ExerciseTraits(tracking: tracking, loadingType: loadingType, laterality: laterality)
    }
}

/// One exercise's sets in a session.
public struct SessionExerciseInput: Codable, Hashable, Sendable {
    public var exerciseId: String
    public var sets: [SetInput]

    public init(exerciseId: String, sets: [SetInput]) {
        self.exerciseId = exerciseId
        self.sets = sets
    }
}

/// The parts of a session the math reads.
public struct SessionInput: Codable, Hashable, Sendable {
    public enum Status: String, Codable, Sendable {
        case inProgress = "in_progress"
        case completed
        case discarded
    }

    public var id: String?
    public var localDate: String
    public var status: Status?
    public var bodyweightLb: Double?
    /// The program day it fulfilled; nil for an ad-hoc workout. Adherence matches on it.
    public var dayKey: String?
    public var exercises: [SessionExerciseInput]

    public init(
        id: String? = nil,
        localDate: String,
        status: Status? = .completed,
        bodyweightLb: Double? = nil,
        dayKey: String? = nil,
        exercises: [SessionExerciseInput]
    ) {
        self.id = id
        self.localDate = localDate
        self.status = status
        self.bodyweightLb = bodyweightLb
        self.dayKey = dayKey
        self.exercises = exercises
    }

    /// Counted in history: completed, or with no status given.
    var isCounted: Bool { status == nil || status == .completed }
}

/// Exercises by id, as the math looks them up.
public typealias ExerciseCatalog = [String: ExerciseInput]

extension ExerciseCatalog {
    public init(indexing exercises: [ExerciseInput]) {
        self = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}
