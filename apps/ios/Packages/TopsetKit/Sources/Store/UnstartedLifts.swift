import Contracts
import Foundation
import SwiftData
import Training

/// The lifts a running workout has outside its program that aren't begun. The account hears of a lift with its first
/// set, so these are kept beside it: signing in on another phone finds them where they were.
struct UnstartedLifts: Codable, Equatable {
    struct Row: Codable, Equatable {
        var type: SetType
        var loadLb: Double?
        var reps: Int?
        var durationS: Double?
        var distanceM: Double?
    }

    struct Lift: Codable, Equatable {
        var id: String
        var exerciseID: String
        var position: Int
        var reps: Bounds?
        var rpe: Bounds?
        var seconds: Bounds?
        var metres: Bounds?
        var loadLb: Double?
        var because: String?
        var note: String?
        var superset: String?
        var restSeconds: Int?
        var supersetRestSeconds: Int?
        var circuitRestSeconds: Int?
        var sets: [Row]
    }

    var lifts: [Lift]

    static func key(_ workoutID: String) -> String { "workout.unstarted.\(workoutID)" }

    static func read(_ workoutID: String, from defaults: UserDefaults) -> UnstartedLifts? {
        defaults.data(forKey: key(workoutID)).flatMap { data in
            Diagnostics.attempt { try JSONDecoder().decode(UnstartedLifts.self, from: data) }
        }
    }

    /// Keeps the workout's lifts as they stand, and nothing once it has none left or is over.
    @MainActor
    static func keep(_ workout: Workout, in defaults: UserDefaults) {
        // Back from the account with its plan still to come: what is kept is what brings the lifts back.
        guard defaults.string(forKey: SyncService.runningKey) != workout.id else { return }
        let lifts = workout.status == .inProgress ? workout.orderedExercises.filter(\.isUnstarted).map(Lift.init) : []
        guard !lifts.isEmpty else { return forget(workout.id, in: defaults) }
        let encoder = JSONEncoder()
        // The same lifts always read the same, so nothing is sent again.
        encoder.outputFormatting = .sortedKeys
        let key = key(workout.id)
        guard let data = Diagnostics.attempt({ try encoder.encode(UnstartedLifts(lifts: lifts)) }),
            data != defaults.data(forKey: key)
        else { return }
        defaults.set(data, forKey: key)
    }

    static func forget(_ workoutID: String, in defaults: UserDefaults) {
        let key = key(workoutID)
        if defaults.object(forKey: key) != nil { defaults.removeObject(forKey: key) }
    }
}

extension UnstartedLifts.Lift {
    init(_ lift: WorkoutExercise) {
        id = lift.id
        exerciseID = lift.exerciseID
        position = lift.position
        reps = lift.repRange
        rpe = lift.rpeRange
        seconds = lift.measure?.seconds
        metres = lift.measure?.distanceM
        loadLb = lift.targetLoadLb
        because = lift.targetReason
        note = lift.note
        superset = lift.superset
        restSeconds = lift.restSeconds
        supersetRestSeconds = lift.supersetRestSeconds
        circuitRestSeconds = lift.circuitRestSeconds
        sets = lift.orderedSets.filter { !$0.isDeleted }.map {
            .init(type: $0.type, loadLb: $0.loadLb, reps: $0.reps, durationS: $0.durationS, distanceM: $0.distanceM)
        }
    }

    /// The lift again, in no workout yet and with no sets. Nil for one this phone's catalog doesn't have.
    func remade(lastSets: [SetInput]?) -> WorkoutExercise? {
        guard let exercise = Catalog.exercise(exerciseID) else { return nil }
        let plan = PrescriptionInput(
            sets: max(1, sets.count(where: \.type.isWork)), reps: reps, rpe: rpe,
            target: loadLb.map { .load(lb: $0) } ?? .rpe)
        let lift = WorkoutExercise(
            exercise: exercise, position: position, plan: plan, targetLoadLb: loadLb,
            lastTime: lastSets.flatMap { exercise.lastTimeText($0) })
        lift.id = id
        if seconds != nil || metres != nil { lift.measure = MeasureRange(seconds: seconds, distanceM: metres) }
        lift.targetReason = because
        lift.note = note
        lift.superset = superset
        lift.restSeconds = restSeconds
        lift.supersetRestSeconds = supersetRestSeconds
        lift.circuitRestSeconds = circuitRestSeconds
        return lift
    }
}

extension WorkoutExercise {
    /// Added outside the program, with no set of it done.
    fileprivate var isUnstarted: Bool { !isDeleted && slotKey == nil && !sets.contains(where: \.isLogged) }
}
