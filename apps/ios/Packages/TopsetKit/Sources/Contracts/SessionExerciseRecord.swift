import Foundation

/// The plan for one exercise as it stood that day. Adherence compares against it.
public struct PrescriptionSnapshot: Codable, Hashable, Sendable {
    public var sets: Int
    public var reps: WireRange?
    public var loadLb: Double?
    public var rpe: WireRange?
    /// "3 × 6–8 @ 8 · 185 lb".
    public var display: String

    public init(sets: Int, reps: WireRange?, loadLb: Double?, rpe: WireRange?, display: String) {
        self.sets = sets
        self.reps = reps
        self.loadLb = loadLb
        self.rpe = rpe
        self.display = display
    }

    enum CodingKeys: String, CodingKey {
        case sets, reps, rpe, display
        case loadLb = "load_lb"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sets = try container.decode(Int.self, forKey: .sets)
        reps = try container.decodeIfPresent(WireRange.self, forKey: .reps)
        loadLb = try container.decodeIfPresent(Double.self, forKey: .loadLb)
        rpe = try container.decodeIfPresent(WireRange.self, forKey: .rpe)
        display = try container.decode(String.self, forKey: .display)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sets, forKey: .sets)
        try container.encode(reps, forKey: .reps)
        try container.encode(loadLb, forKey: .loadLb)
        try container.encode(rpe, forKey: .rpe)
        try container.encode(display, forKey: .display)
    }
}

/// One exercise in a workout: `SessionExercise` in packages/schema/src/log.ts.
public struct SessionExerciseRecord: Codable, Hashable, Sendable {
    public var id: SessionExerciseID
    public var meta: RowMeta
    /// A catalog slug, "barbell-bench-press".
    public var exerciseId: String
    /// The program slot it was done for, "push-a.2"; nil when added on the fly.
    public var slotKey: String?
    public var position: Int
    /// The superset's letter, shared by the lifts done in turn; nil on its own.
    public var superset: String?
    public var prescribed: PrescriptionSnapshot?
    public var note: String?
    public var sets: [LoggedSetRecord]
    /// Heart rate and splits of a run; nil for every other exercise.
    public var run: RunDetailRecord?
    /// Its rests as a HIIT workout's move; nil for every other lift.
    public var circuit: CircuitRecord?

    public init(
        id: SessionExerciseID,
        meta: RowMeta,
        exerciseId: String,
        slotKey: String? = nil,
        position: Int,
        superset: String? = nil,
        prescribed: PrescriptionSnapshot?,
        note: String?,
        sets: [LoggedSetRecord],
        run: RunDetailRecord? = nil,
        circuit: CircuitRecord? = nil
    ) {
        self.id = id
        self.meta = meta
        self.exerciseId = exerciseId
        self.slotKey = slotKey
        self.position = position
        self.superset = superset
        self.prescribed = prescribed
        self.note = note
        self.sets = sets
        self.run = run
        self.circuit = circuit
    }

    enum CodingKeys: String, CodingKey {
        case id, position, superset, prescribed, note, sets, run, circuit
        case exerciseId = "exercise_id"
        case slotKey = "slot_key"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(SessionExerciseID.self, forKey: .id)
        meta = try RowMeta(from: decoder)
        exerciseId = try container.decode(String.self, forKey: .exerciseId)
        slotKey = try container.decodeIfPresent(String.self, forKey: .slotKey)
        position = try container.decode(Int.self, forKey: .position)
        superset = try container.decodeIfPresent(String.self, forKey: .superset)
        prescribed = try container.decodeIfPresent(PrescriptionSnapshot.self, forKey: .prescribed)
        note = try container.decodeIfPresent(String.self, forKey: .note)
        sets = try container.decode([LoggedSetRecord].self, forKey: .sets)
        run = try container.decodeIfPresent(RunDetailRecord.self, forKey: .run)
        circuit = try container.decodeIfPresent(CircuitRecord.self, forKey: .circuit)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try meta.encode(to: encoder)
        try container.encode(exerciseId, forKey: .exerciseId)
        try container.encode(slotKey, forKey: .slotKey)
        try container.encode(position, forKey: .position)
        try container.encode(superset, forKey: .superset)
        try container.encode(prescribed, forKey: .prescribed)
        try container.encode(note, forKey: .note)
        try container.encode(sets, forKey: .sets)
        try container.encode(run, forKey: .run)
        try container.encode(circuit, forKey: .circuit)
    }
}
