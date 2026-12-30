import Foundation

/// What a lifter would call the same workout: its sets, numbers, lifts and
/// notes, without who wrote each row, when, or what was planned for it.
public struct TrainedSession: Hashable, Sendable {
    public struct Exercise: Hashable, Sendable {
        let id: SessionExerciseID
        let exerciseId: String
        let superset: String?
        let note: String?
        let run: RunDetailRecord?
        let circuit: CircuitRecord?
        let sets: [LoggedSetRecord.Trained]
    }

    let name: String
    let status: SessionRecord.Status
    let localDate: String
    let startedAt: Date?
    let endedAt: Date?
    let note: String?
    let healthWorkoutId: String?
    public let exercises: [Exercise]
}

extension LoggedSetRecord {
    /// The set as it was done.
    struct Trained: Hashable, Sendable {
        struct Numbers: Hashable, Sendable {
            let type: SetType
            let loadLb: Double?
            let loadInDoubt: Bool
            let reps: Int?
            let durationS: Double?
            let distanceM: Double?
        }

        let id: SetID
        let numbers: Numbers
        let rpe: Double?
        let completedAt: Date
    }

    var trained: Trained {
        Trained(
            id: id,
            numbers: .init(
                type: type, loadLb: loadLb, loadInDoubt: loadInDoubt, reps: reps, durationS: durationS,
                distanceM: distanceM),
            rpe: rpe, completedAt: completedAt)
    }
}

extension SessionRecord {
    public var trained: TrainedSession {
        TrainedSession(
            name: name, status: status, localDate: localDate, startedAt: startedAt, endedAt: endedAt, note: note,
            healthWorkoutId: healthWorkoutId,
            exercises: exercises.map {
                .init(
                    id: $0.id, exerciseId: $0.exerciseId, superset: $0.superset, note: $0.note, run: $0.run,
                    circuit: $0.circuit, sets: $0.sets.map(\.trained))
            })
    }

    /// The record as the server hands it back: times lose the parts of a
    /// second the wire leaves out, so it compares equal to what was sent.
    public func asSent() throws -> SessionRecord {
        try WireFormat.decoder().decode(SessionRecord.self, from: WireFormat.encoder().encode(self))
    }

    /// The lifts whose sets differ between this workout and `other`, for their figures.
    public func liftsChanged(from other: SessionRecord) -> Set<String> {
        guard status == other.status, localDate == other.localDate else {
            return Set((exercises + other.exercises).map(\.exerciseId))
        }
        let here = Set(trained.exercises)
        let there = Set(other.trained.exercises)
        return Set(here.symmetricDifference(there).map(\.exerciseId))
    }
}
