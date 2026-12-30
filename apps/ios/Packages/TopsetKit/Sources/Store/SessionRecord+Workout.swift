import Contracts
import Foundation
import Training

/// The server's limits on a workout (`Session` in packages/schema/src/log.ts).
/// A workout over any of them is refused whole, every day, so the phone fits
/// each value inside them as it sends: a set is never lost to a typo.
enum SessionLimits {
    static let nameLength = 40
    static let noteLength = 1000
    static let exerciseNoteLength = 1000
    static let healthIDLength = 64
    static let maxLoadLb = 2000.0
    static let maxReps = 100
}

extension SessionRecord {
    /// The workout as the API stores it. Rows that were planned but never
    /// logged stay on the phone: the server only hears about real sets.
    /// A program day names its program, the version and week it ran in and
    /// each lift's slot, so the day still counts as done after a sign-in
    /// brings the workout back, and the lifter's AI sees it done too.
    init?(workout: Workout, athleteID: AthleteID, program: Program? = nil) {
        guard let id = SessionID(rawValue: workout.id) else { return nil }
        let meta = RowMeta(
            athleteId: athleteID, createdAt: workout.createdAt, updatedAt: workout.updatedAt, rev: workout.rev)
        let exercises = workout.orderedExercises.enumerated().compactMap { index, exercise in
            SessionExerciseRecord(exercise: exercise, position: index + 1, athleteID: athleteID)
        }
        self.init(
            id: id,
            meta: meta,
            name: Self.fitted(name: workout.name),
            status: Status(rawValue: workout.status.rawValue) ?? .inProgress,
            localDate: workout.localDate,
            tz: workout.timeZone,
            startedAt: workout.startedAt,
            endedAt: workout.endedAt,
            note: workout.note.flatMap { SessionLimits.fitted($0, to: SessionLimits.noteLength) },
            exercises: exercises
        )
        healthWorkoutId = workout.healthWorkoutID.flatMap { $0.count <= SessionLimits.healthIDLength ? $0 : nil }
        link(workout, to: program)
    }

    /// The program, version, day and week the workout was, when it was one of
    /// `program`'s days; left empty when the ids aren't ones the server takes.
    private mutating func link(_ workout: Workout, to program: Program?) {
        guard let program, workout.programID == program.id, ProgramID(rawValue: program.id) != nil,
            let dayKey = workout.dayKey, SessionLimits.isKey(dayKey)
        else { return }
        programId = program.id
        self.dayKey = dayKey
        // The version live when the workout started: the newest made by then.
        let version =
            program.versions.filter { $0.createdAt <= workout.startedAt }.max { $0.number < $1.number }
            ?? program.versions.min { $0.number < $1.number }
        versionId = version.flatMap { VersionID(rawValue: $0.id)?.rawValue }
        week = program.calendar.map { $0.week(of: workout.startedAt) }.flatMap { $0 >= 1 ? $0 : nil }
        let slots = Dictionary(
            workout.orderedExercises.compactMap { lift in lift.slotKey.map { (lift.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        for index in exercises.indices {
            exercises[index].slotKey = slots[exercises[index].id.rawValue].flatMap {
                SessionLimits.isSlotKey($0) ? $0 : nil
            }
        }
    }

    /// The name trimmed to fit, or "Workout" when nothing is left.
    static func fitted(name: String) -> String {
        SessionLimits.fitted(name, to: SessionLimits.nameLength) ?? "Workout"
    }
}

extension SessionLimits {
    /// Text cut to `length` UTF-16 units, as the server counts, never
    /// splitting a character, without spaces around it; nil when empty.
    static func fitted(_ text: String, to length: Int) -> String? {
        var cut = ""
        var units = 0
        for character in text.trimmingCharacters(in: .whitespacesAndNewlines) {
            units += character.utf16.count
            guard units <= length else { break }
            cut.append(character)
        }
        let trimmed = cut.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// A load the server can store: never below 0 or above its ceiling.
    static func fitted(loadLb: Double?) -> Double? {
        loadLb.flatMap { $0.isFinite ? min(max($0, 0), maxLoadLb) : nil }
    }

    /// Reps the server can store: 0 to its ceiling.
    static func fitted(reps: Int?) -> Int? {
        reps.map { min(max($0, 0), maxReps) }
    }

    /// Whole seconds, at least one; nil for none.
    static func fitted(durationS: Double?) -> Double? {
        guard let durationS, durationS.isFinite else { return nil }
        let whole = durationS.rounded()
        return whole >= 1 ? whole : nil
    }

    /// A day key the server takes: "upper-a".
    static func isKey(_ key: String) -> Bool {
        (1...24).contains(key.count) && key.allSatisfy { $0.isASCII && ($0.isLowercase || $0.isNumber || $0 == "-") }
    }

    /// A slot key the server takes: "upper-a.2".
    static func isSlotKey(_ key: String) -> Bool {
        let parts = key.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let number = parts.last, (1...2).contains(number.count),
            number.allSatisfy(\.isASCII), number.allSatisfy(\.isNumber), let day = parts.first
        else { return false }
        return isKey(String(day))
    }

    /// A run's detail inside the server's bounds: figures it can't hold
    /// are dropped, never the run (RunDetail in packages/schema/src/log.ts).
    static func fitted(run: RunDetailRecord) -> RunDetailRecord {
        let bpm: (Int?) -> Int? = { value in value.flatMap { (30...250).contains($0) ? $0 : nil } }
        let splits = run.splits.prefix(200).compactMap { split -> RunDetailRecord.Split? in
            guard split.meters.isFinite, (1...50_000).contains(split.meters), (1...86_400).contains(split.seconds)
            else { return nil }
            return RunDetailRecord.Split(meters: split.meters, seconds: split.seconds, avgBpm: bpm(split.avgBpm))
        }
        let gain = run.elevationGainM.flatMap { $0.isFinite && (0...20_000).contains($0) ? $0 : nil }
        let steps = run.steps.flatMap { (1...500_000).contains($0) ? $0 : nil }
        let zones = run.zoneSeconds.flatMap { $0.count == 5 ? $0.map { min(max($0, 0), 86_400) } : nil }
        return RunDetailRecord(
            avgBpm: bpm(run.avgBpm), maxBpm: bpm(run.maxBpm), elevationGainM: gain, steps: steps,
            effort: run.effort.flatMap(CardioEffort.init(rawValue:))?.rawValue, zoneSeconds: zones, splits: splits)
    }

    /// Metres, never negative.
    static func fitted(distanceM: Double?) -> Double? {
        distanceM.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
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
            loadLb: SessionLimits.fitted(loadLb: exercise.targetLoadLb),
            rpe: exercise.rpeRange.map { WireRange(min: $0.min, max: $0.max) },
            display: Self.display(exercise)
        )
        self.init(
            id: id,
            meta: RowMeta(athleteId: athleteID, createdAt: created, updatedAt: updated, rev: 1),
            exerciseId: exercise.exerciseID,
            position: position,
            superset: exercise.superset.flatMap { $0.count == 1 ? $0 : nil },
            prescribed: prescribed,
            note: exercise.note.flatMap { SessionLimits.fitted($0, to: SessionLimits.exerciseNoteLength) },
            sets: logged.enumerated().compactMap { index, set in
                LoggedSetRecord(set: set, position: index + 1, athleteID: athleteID)
            },
            run: exercise.run.map(SessionLimits.fitted(run:)),
            circuit: exercise.circuit
        )
    }

    /// "3 × 6–8 @ 7–8 · 185 lb", within the schema's 80 characters.
    static func display(_ exercise: WorkoutExercise) -> String {
        var text = exercise.planText
        if let rpe = exercise.rpeRange {
            let range = rpe.min == rpe.max ? decimalText(rpe.min) : "\(decimalText(rpe.min))–\(decimalText(rpe.max))"
            text += " @ \(range)"
        }
        if !exercise.isSetBySet, let load = exercise.targetLoadLb { text += " · \(loadLabel(load))" }
        return String(text.prefix(80))
    }
}

extension LoggedSetRecord {
    init?(set: WorkoutSet, position: Int, athleteID: AthleteID) {
        guard let id = SetID(rawValue: set.id), let completedAt = set.completedAt else { return nil }
        let planned = Planned(
            loadLb: SessionLimits.fitted(loadLb: set.plannedLoadLb), reps: SessionLimits.fitted(reps: set.plannedReps))
        self.init(
            id: id,
            meta: RowMeta(
                athleteId: athleteID, createdAt: set.createdAt, updatedAt: set.updatedAt, rev: 1 + set.editCount),
            position: position,
            type: SetType(rawValue: set.type.rawValue) ?? .working,
            loadLb: SessionLimits.fitted(loadLb: set.loadLb),
            loadInDoubt: set.loadInDoubt,
            reps: set.durationS == nil ? SessionLimits.fitted(reps: set.reps) : nil,
            durationS: SessionLimits.fitted(durationS: set.durationS),
            distanceM: SessionLimits.fitted(distanceM: set.distanceM),
            rpe: set.rpe.flatMap(RPE.whole),
            completedAt: completedAt,
            loggedVia: LoggedSetRecord.LoggedVia(rawValue: set.via.rawValue) ?? .row,
            planned: planned.loadLb == nil && planned.reps == nil ? nil : planned,
            editCount: set.editCount
        )
    }
}
