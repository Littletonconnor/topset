import Contracts
import Foundation
import Training

extension SessionRecord {
    /// The workout as the API stores it. Rows that were planned but never
    /// logged stay on the phone: the server only hears about real sets.
    init?(workout: Workout, athleteID: AthleteID) {
        guard let id = SessionID(rawValue: workout.id) else { return nil }
        let meta = RowMeta(
            athleteId: athleteID, createdAt: workout.createdAt, updatedAt: workout.updatedAt, rev: workout.rev)
        let exercises = workout.orderedExercises.enumerated().compactMap { index, exercise in
            SessionExerciseRecord(exercise: exercise, position: index + 1, athleteID: athleteID)
        }
        self.init(
            id: id,
            meta: meta,
            name: workout.name,
            status: Status(rawValue: workout.status.rawValue) ?? .inProgress,
            localDate: workout.localDate,
            tz: workout.timeZone,
            startedAt: workout.startedAt,
            endedAt: workout.endedAt,
            note: workout.note,
            exercises: exercises
        )
        healthWorkoutId = workout.healthWorkoutID
    }
}

extension SessionExerciseRecord {
    init?(exercise: WorkoutExercise, position: Int, athleteID: AthleteID) {
        guard let id = SessionExerciseID(rawValue: exercise.id) else { return nil }
        let logged = exercise.orderedSets.filter(\.isLogged)
        guard !logged.isEmpty else { return nil }
        let created = logged.first?.createdAt ?? .now
        let updated = logged.map(\.updatedAt).max() ?? created
        let prescribed = PrescriptionSnapshot(
            sets: min(max(exercise.plannedSets, 1), 10),
            reps: exercise.repRange.map { WireRange(min: $0.min, max: $0.max) },
            loadLb: exercise.targetLoadLb,
            rpe: exercise.rpeRange.map { WireRange(min: $0.min, max: $0.max) },
            display: Self.display(exercise)
        )
        self.init(
            id: id,
            meta: RowMeta(athleteId: athleteID, createdAt: created, updatedAt: updated, rev: 1),
            exerciseId: exercise.exerciseID,
            position: position,
            superset: exercise.superset,
            prescribed: prescribed,
            note: exercise.note,
            sets: logged.enumerated().compactMap { index, set in
                LoggedSetRecord(set: set, position: index + 1, athleteID: athleteID)
            }
        )
    }

    /// "3 × 6–8 @ 7–8 · 185 lb", within the schema's 80 characters.
    static func display(_ exercise: WorkoutExercise) -> String {
        var text = exercise.planText
        if let rpe = exercise.rpeRange {
            let range = rpe.min == rpe.max ? decimalText(rpe.min) : "\(decimalText(rpe.min))–\(decimalText(rpe.max))"
            text += " @ \(range)"
        }
        if let load = exercise.targetLoadLb { text += " · \(loadLabel(load))" }
        return String(text.prefix(80))
    }
}

extension LoggedSetRecord {
    init?(set: WorkoutSet, position: Int, athleteID: AthleteID) {
        guard let id = SetID(rawValue: set.id), let completedAt = set.completedAt else { return nil }
        let planned = Planned(loadLb: set.plannedLoadLb, reps: set.plannedReps)
        self.init(
            id: id,
            meta: RowMeta(
                athleteId: athleteID, createdAt: set.createdAt, updatedAt: set.updatedAt, rev: 1 + set.editCount),
            position: position,
            type: SetType(rawValue: set.type.rawValue) ?? .working,
            loadLb: set.loadLb,
            reps: set.durationS == nil ? set.reps : nil,
            durationS: set.durationS,
            distanceM: set.distanceM,
            rpe: set.rpe.flatMap(RPE.whole),
            completedAt: completedAt,
            loggedVia: LoggedSetRecord.LoggedVia(rawValue: set.via.rawValue) ?? .row,
            planned: planned.loadLb == nil && planned.reps == nil ? nil : planned,
            editCount: set.editCount
        )
    }
}
