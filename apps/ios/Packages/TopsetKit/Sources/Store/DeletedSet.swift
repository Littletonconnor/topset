import Foundation
import Training

/// A set just deleted from a workout, kept so Undo can put it back exactly
/// as it was: same id, place and numbers.
public struct DeletedSet {
    let id: String
    let position: Int
    let typeRaw: String
    let loadLb: Double?
    let loadInDoubt: Bool
    let reps: Int?
    let durationS: Double?
    let distanceM: Double?
    let rpe: Double?
    let completedAt: Date?
    let viaRaw: String
    let plannedLoadLb: Double?
    let plannedReps: Int?
    let ownReps: Bounds?
    let editCount: Int
    let createdAt: Date
    let exercise: WorkoutExercise

    init?(_ set: WorkoutSet) {
        guard let exercise = set.exercise else { return nil }
        id = set.id
        position = set.position
        typeRaw = set.typeRaw
        loadLb = set.loadLb
        loadInDoubt = set.loadInDoubt
        reps = set.reps
        durationS = set.durationS
        distanceM = set.distanceM
        rpe = set.rpe
        completedAt = set.completedAt
        viaRaw = set.viaRaw
        plannedLoadLb = set.plannedLoadLb
        plannedReps = set.plannedReps
        ownReps = set.ownReps
        editCount = set.editCount
        createdAt = set.createdAt
        self.exercise = exercise
    }

    /// A new model with the deleted set's values.
    func remade() -> WorkoutSet {
        let set = WorkoutSet(position: position, row: .init(type: .working, loadLb: loadLb, reps: reps))
        set.id = id
        set.typeRaw = typeRaw
        set.loadInDoubt = loadInDoubt
        set.durationS = durationS
        set.distanceM = distanceM
        set.rpe = rpe
        set.completedAt = completedAt
        set.viaRaw = viaRaw
        set.plannedLoadLb = plannedLoadLb
        set.plannedReps = plannedReps
        set.ownReps = ownReps
        set.editCount = editCount
        set.createdAt = createdAt
        set.updatedAt = .now
        return set
    }
}
