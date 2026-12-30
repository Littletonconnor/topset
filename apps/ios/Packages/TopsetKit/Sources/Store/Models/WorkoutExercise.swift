import Contracts
import Foundation
import SwiftData
import Training

/// One exercise in a workout, with the plan it was started with.
@Model
public final class WorkoutExercise {
    /// "sex_" and a ULID.
    @Attribute(.unique) public var id: String
    /// A catalog slug, "barbell-bench-press".
    public var exerciseID: String
    /// Kept with the row so History reads without the catalog.
    public var name: String
    public var position: Int
    /// The plan: sets, rep range and RPE range, and the load it aimed for.
    public var plannedSets: Int
    public var repsMin: Double?
    public var repsMax: Double?
    public var rpeMin: Double?
    public var rpeMax: Double?
    public var targetLoadLb: Double?
    /// In a program written in percents: the percent today's weight is, of the
    /// lifter's max then. Nil for a weight that came from anywhere else.
    public var percent: Double?
    public var maxLb: Double?
    /// The last working set goes past its reps while there are some left.
    public var amrapLast = false
    /// For a hold, carry or piece of cardio: the seconds and metres it aims
    /// for. Nil for lifts counted in reps.
    public var secondsMin: Double?
    public var secondsMax: Double?
    public var metresMin: Double?
    public var metresMax: Double?
    /// "185 × 8, 8, 7 @ 9", frozen when the exercise was added.
    public var lastTime: String?
    public var note: String?
    /// Why the target load is what it is, in the house voice: the progression's
    /// "Hit 8, 8, 8. Adding 5." or "6 weeks since last time. Starting at 170."
    /// Nil when nothing set it.
    public var targetReason: String?
    /// The program slot this exercise fills today; nil when it was added
    /// mid-workout. A swap moves it to the new lift.
    public var slotKey: String?
    /// The superset this lift is in: a letter its lifts share, done in turn
    /// one set each ("A"). Nil on its own. A superset's lifts sit next to
    /// each other in the workout.
    public var superset: String?
    /// The rest after each round of the superset, in seconds; nil uses the
    /// last lift's usual rest. The same on every lift of the superset.
    public var supersetRestSeconds: Int?
    /// On a HIIT workout's move: the rest before the next move of the round, in
    /// seconds. Its moves share a `superset` letter, and `supersetRestSeconds`
    /// is the rest between rounds. Nil on every other lift.
    public var circuitRestSeconds: Int?
    /// The rest between this lift's sets, in seconds: the program's, or the
    /// length picked in the rest timer today. Nil uses the lift's usual rest.
    public var restSeconds: Int?
    /// A top set and back-offs: how much lighter the back-offs are, in
    /// percent. Today's top set sets them once it is logged. Nil otherwise.
    public var backoffPct: Int?
    /// Rest-pause, myo-reps or a drop set: the scheme's wire name, and how
    /// many minis or drops, the pause between them and how much lighter each
    /// drop is. Nil for straight sets and top + back-offs. Mini sets and
    /// drops are their own rows after each working set, added as it is logged.
    public var setSchemeRaw: String?
    public var miniSets: Int?
    public var pauseSeconds: Int?
    public var dropPct: Int?
    /// On a bodyweight lift: `.added` after Add weight, `.repsOnly` after
    /// Bodyweight only, nil to decide from the lift and its sets (see `loadMode`).
    public var chosenLoadMode: LoadMode?
    /// A run's heart rate and splits as JSON: SwiftData can't store a record
    /// with its own coding keys as a composite attribute.
    var runData: Data?
    public var workout: Workout?
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSet.exercise)
    public var sets: [WorkoutSet] = []

    public init(
        exercise: CatalogExercise, position: Int, plan: PrescriptionInput, targetLoadLb: Double?, lastTime: String?
    ) {
        id = SessionExerciseID().rawValue
        exerciseID = exercise.id
        name = exercise.name
        self.position = position
        plannedSets = plan.sets
        repsMin = plan.reps?.min
        repsMax = plan.reps?.max
        rpeMin = plan.rpe?.min
        rpeMax = plan.rpe?.max
        self.targetLoadLb = targetLoadLb
        self.lastTime = lastTime
    }

    /// The lift's values in a new model, its id included, outside any workout
    /// and with no sets: what puts a lift back after Undo.
    init(copying lift: WorkoutExercise) {
        id = lift.id
        exerciseID = lift.exerciseID
        name = lift.name
        position = lift.position
        plannedSets = lift.plannedSets
        repsMin = lift.repsMin
        repsMax = lift.repsMax
        rpeMin = lift.rpeMin
        rpeMax = lift.rpeMax
        targetLoadLb = lift.targetLoadLb
        percent = lift.percent
        maxLb = lift.maxLb
        amrapLast = lift.amrapLast
        secondsMin = lift.secondsMin
        secondsMax = lift.secondsMax
        metresMin = lift.metresMin
        metresMax = lift.metresMax
        lastTime = lift.lastTime
        note = lift.note
        targetReason = lift.targetReason
        slotKey = lift.slotKey
        superset = lift.superset
        supersetRestSeconds = lift.supersetRestSeconds
        circuitRestSeconds = lift.circuitRestSeconds
        restSeconds = lift.restSeconds
        backoffPct = lift.backoffPct
        setSchemeRaw = lift.setSchemeRaw
        miniSets = lift.miniSets
        pauseSeconds = lift.pauseSeconds
        dropPct = lift.dropPct
        chosenLoadMode = lift.chosenLoadMode
        runData = lift.runData
    }

    /// Warm-ups first, then working sets, in the order they were planned.
    public var orderedSets: [WorkoutSet] {
        sets.sorted { $0.position < $1.position }
    }

    public var repRange: Bounds? {
        guard let repsMin, let repsMax else { return nil }
        return Bounds(min: repsMin, max: repsMax)
    }

    public var rpeRange: Bounds? {
        guard let rpeMin, let rpeMax else { return nil }
        return Bounds(min: rpeMin, max: rpeMax)
    }

    /// The time and distance the plan aims for, or nil for a lift counted in reps.
    public var measure: MeasureRange? {
        get {
            let seconds = secondsMin.map { Bounds(min: $0, max: secondsMax ?? $0) }
            let metres = metresMin.map { Bounds(min: $0, max: metresMax ?? $0) }
            return seconds == nil && metres == nil ? nil : MeasureRange(seconds: seconds, distanceM: metres)
        }
        set {
            secondsMin = newValue?.seconds?.min
            secondsMax = newValue?.seconds?.max
            metresMin = newValue?.distanceM?.min
            metresMax = newValue?.distanceM?.max
        }
    }

    /// What the progression reads this exercise aimed for: its time or
    /// distance, else the load, else an effort.
    public var target: Target {
        if let measured = measure?.target(loadLb: targetLoadLb) { return measured }
        return targetLoadLb.map { .load(lb: $0) } ?? .rpe
    }

    /// How today's sets are done, as a program slot names it.
    public var scheme: Prescription.Scheme {
        if backoffPct != nil { return .topBackoff }
        return setSchemeRaw.flatMap(Prescription.Scheme.init(rawValue:)) ?? .straight
    }

    /// Today's rest-pause, myo-reps or drop set, or nil. A lift in a superset
    /// takes none: its next set is the other lift's.
    public var style: SetStyle? {
        guard superset == nil, let setSchemeRaw else { return nil }
        return SetStyle(.init(scheme: setSchemeRaw, miniSets: miniSets, pauseS: pauseSeconds, dropPct: dropPct))
    }

    /// Today's scheme and its settings.
    public var schemeSettings: SchemeSettings {
        SchemeSettings(
            scheme, backoffPct: backoffPct, miniSets: miniSets, pauseSeconds: pauseSeconds, dropPct: dropPct)
    }

    /// Takes the scheme and its settings from a program slot, another lift or the Sets sheet.
    public func takeStyle(_ settings: SchemeSettings) {
        let scheme = settings.scheme
        backoffPct = scheme == .topBackoff ? (settings.backoffPct ?? 10) : nil
        let styled = scheme != .straight && scheme != .topBackoff
        setSchemeRaw = styled ? scheme.rawValue : nil
        miniSets = styled ? settings.miniSets : nil
        pauseSeconds = styled ? settings.pauseSeconds : nil
        dropPct = scheme == .drop ? settings.dropPct : nil
    }

    /// "3 × 6–8", or "200 × 5, 235 × 5, 265 × 5+" for sets that differ: the plan as the subtitle shows it.
    public var planText: String {
        setsText ?? StartingPlan.display(sets: plannedSets, reps: repRange)
    }

    /// A run's heart rate and splits, from Apple Health or typed with it; nil
    /// for every other exercise and for a run nothing measured.
    public var run: RunDetailRecord? {
        get {
            runData.flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode(RunDetailRecord.self, from: data) }
            }
        }
        set { runData = newValue.flatMap { value in Diagnostics.attempt { try JSONEncoder().encode(value) } } }
    }
}
