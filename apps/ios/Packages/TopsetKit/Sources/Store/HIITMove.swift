import Foundation
import Training

/// One move of a HIIT workout as the lifter types it: 35 lb goblet squats for 40 seconds, elbows in.
public struct HIITMove: Identifiable, Hashable, Sendable {
    /// What a set of it is counted in.
    public enum Amount: Hashable, Sendable {
        case seconds(Int)
        case reps(Int)
    }

    public let id: UUID
    public var exerciseID: String
    public var name: String
    /// Nil for a move done with no weight.
    public var loadLb: Double?
    public var amount: Amount
    public var note: String?

    public static let usualAmount = Amount.seconds(40)

    public init(
        id: UUID = UUID(), exerciseID: String, name: String, loadLb: Double? = nil, amount: Amount = usualAmount,
        note: String? = nil
    ) {
        self.id = id
        self.exerciseID = exerciseID
        self.name = name
        self.loadLb = loadLb
        self.amount = amount
        self.note = note
    }

    public init(_ exercise: CatalogExercise) {
        self.init(exerciseID: exercise.id, name: exercise.name)
    }

    /// The move as a workout did it; nil when none of its sets were logged.
    public init?(_ lift: WorkoutExercise) {
        guard let set = lift.orderedSets.last(where: { $0.isLogged && $0.type.isWork }) else { return nil }
        // The time it aimed for, rather than one stopped early.
        let seconds = lift.secondsMin ?? set.durationS
        guard let amount = set.reps.map(Amount.reps) ?? seconds.map({ .seconds(Int($0.rounded())) }) else { return nil }
        self.init(
            exerciseID: lift.exerciseID, name: lift.name, loadLb: set.loadLb.flatMap { $0 > 0 ? $0 : nil },
            amount: amount, note: lift.note)
    }

    /// The same move to do once more in a workout, as a move of its own.
    public var another: HIITMove {
        HIITMove(exerciseID: exerciseID, name: name, loadLb: loadLb, amount: amount, note: note)
    }

    /// "35 lb · 0:40", "15 reps".
    public var detail: String {
        [loadLb.map { loadLabel($0) }, amount.text].compactMap(\.self).joined(separator: " · ")
    }

    /// How long a set takes, reps at a pace of three seconds each.
    var workSeconds: Int {
        switch amount {
        case .seconds(let seconds): seconds
        case .reps(let reps): reps * 3
        }
    }
}

extension HIITMove.Amount {
    /// Nil when it is counted in reps.
    public var seconds: Int? { if case .seconds(let seconds) = self { seconds } else { nil } }
    /// Nil when it is done for a time.
    public var reps: Int? { if case .reps(let reps) = self { reps } else { nil } }

    /// "0:40", "15 reps", "1 rep".
    public var text: String {
        switch self {
        case .seconds(let seconds): timeText(Double(seconds))
        case .reps(let reps): reps == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps")
        }
    }
}

extension HIITMove {
    /// What a lifter who hasn't done a HIIT workout sees first: moves most gyms and living rooms have room for.
    private static let starterIDs = [
        "goblet-squat", "burpee", "kettlebell-swing", "push-up", "mountain-climber", "jump-squat", "jumping-jack",
        "dumbbell-thruster", "plank", "high-knees", "russian-twist", "bodyweight-lunge",
    ]

    public static func starters(in gym: GymLifts) -> [HIITMove] {
        starterIDs.filter(gym.has).compactMap(Catalog.exercise).map { HIITMove($0) }
    }
}
