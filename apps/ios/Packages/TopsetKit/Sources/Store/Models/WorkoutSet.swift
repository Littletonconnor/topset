import Contracts
import Foundation
import SwiftData
import Training

/// One set row. Rows are planned when an exercise is added, pre-filled with
/// the target, and become logged sets when the check is tapped.
@Model
public final class WorkoutSet {
    public enum Via: String, Codable, Sendable {
        /// The check on the row itself.
        case row
        /// The Log set button in the dock.
        case dock
        /// Logged with the app closed: the Lock Screen, the Dynamic Island, Siri,
        /// Shortcuts, Control Center or the Action button.
        case liveActivity = "live_activity"
        /// Logged on the Apple Watch.
        case watch
    }

    /// "set_" and a ULID.
    @Attribute(.unique) public var id: String
    public var position: Int
    var typeRaw: String
    public var loadLb: Double?
    /// The weight looks mistyped, and the lifter hasn't fixed or confirmed it.
    public var loadInDoubt = false
    public var reps: Int?
    /// Seconds held or worked, for holds and cardio. Sets logged before this
    /// field kept a hold's seconds in `reps`.
    public var durationS: Double?
    /// Metres, for carries and cardio.
    public var distanceM: Double?
    /// True RPE; nil when not rated.
    public var rpe: Double?
    /// When the check was tapped; nil while the row is only planned.
    public var completedAt: Date?
    var viaRaw: String
    /// The pre-filled numbers, so "as planned" and "nudged" can be told apart.
    public var plannedLoadLb: Double?
    public var plannedReps: Int?
    /// The reps the program asks of this set alone, on a lift whose sets differ; see `ownReps`.
    var repsMin: Double?
    var repsMax: Double?
    /// Edits made after logging.
    public var editCount: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var exercise: WorkoutExercise?

    public init(position: Int, row: Prefill.Row) {
        id = SetID().rawValue
        self.position = position
        typeRaw = row.type.rawValue
        loadLb = row.loadLb
        reps = row.reps
        durationS = row.durationS
        distanceM = row.distanceM
        viaRaw = Via.row.rawValue
        plannedLoadLb = row.loadLb
        plannedReps = row.reps
        editCount = 0
        createdAt = .now
        updatedAt = .now
    }

    public var type: SetType {
        get { SetType(rawValue: typeRaw) ?? .working }
        set { typeRaw = newValue.rawValue }
    }

    public var via: Via {
        get { Via(rawValue: viaRaw) ?? .row }
        set { viaRaw = newValue.rawValue }
    }

    public var isLogged: Bool { completedAt != nil }

    /// A warm-up the lifter went past: not logged, and a working set of its
    /// lift or superset is. It stays on the page to log, but nothing waits for it.
    public var isPassed: Bool {
        guard type == .warmup, !isLogged, let exercise else { return false }
        return exercise.supersetLifts.contains { lift in lift.sets.contains { $0.isLogged && $0.type.isWork } }
    }

    /// Still to do: not logged, and not a warm-up the lifter went past.
    public var isToDo: Bool { !isLogged && !isPassed }

    /// The set as a prefill row, for copying it into a new one.
    public var row: Prefill.Row {
        Prefill.Row(type: type, loadLb: loadLb, reps: reps, durationS: durationS, distanceM: distanceM)
    }

    /// The set as logged, for showing it. What reads bests and targets takes a lift's `counted` sets.
    public var input: SetInput {
        SetInput(type: type, loadLb: loadLb, reps: reps, rpe: rpe, durationS: durationS, distanceM: distanceM)
    }
}

extension Sequence<WorkoutSet> {
    /// One lift's sets as the training math reads them: a weight in doubt left out.
    public var counted: [SetInput] { LoadInDoubt.counted(map { ($0.input, $0.loadInDoubt) }) }
}

extension WorkoutSet {
    /// The last working set of a lift whose program asks for more reps while there are some left: "3+".
    public var goesPastReps: Bool {
        guard type.isWork, !isLogged, let exercise, exercise.amrapLast else { return false }
        return exercise.orderedSets.last { $0.type.isWork }?.id == id
    }
}
