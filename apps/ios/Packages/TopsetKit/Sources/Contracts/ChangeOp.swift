import Foundation

/// The fields an `update_prescription` edit may set. A field left out stays as
/// it was; a nullable field sent as null is cleared, so those are double
/// optionals: `nil` leaves it, `.some(nil)` clears it.
public struct PrescriptionPatch: Hashable, Sendable {
    /// What the patch does to the last set: makes it as many reps as possible,
    /// or back to the prescribed reps.
    public enum LastSet: Hashable, Sendable {
        case asManyAsPossible
        case prescribed
    }

    public var superset: String??
    public var sets: Int?
    public var reps: WireRange??
    public var lastSet: LastSet?
    public var target: LoadTarget?
    public var rpe: WireRange??
    public var scheme: Prescription.Scheme?
    public var backoffPct: Int??
    public var miniSets: Int??
    public var pauseSeconds: Int??
    public var dropPct: Int??
    public var restSeconds: Int??
    public var stepLb: Double??
    public var progression: PlanProgression??
    public var warmups: Prescription.Warmups?
    public var note: String??
    /// Every working set in order; empty makes every set the same, and so does a
    /// change to the sets, reps, style or weight that leaves this out.
    public var bySet: [SetDose]?
    /// The weeks the lift is written out for; empty makes every week the same.
    public var byWeek: [WeekDose]?

    public init(
        sets: Int? = nil,
        reps: WireRange?? = nil,
        target: LoadTarget? = nil,
        rpe: WireRange?? = nil,
        restSeconds: Int?? = nil
    ) {
        self.sets = sets
        self.reps = reps
        self.target = target
        self.rpe = rpe
        self.restSeconds = restSeconds
    }

    /// The prescription with this patch applied. A field it changes holds in every week, unless it sends the weeks too.
    public func applied(to prescription: Prescription) -> Prescription {
        var next = prescription
        Self.set(superset, \.superset, on: &next)
        Self.set(sets, \.sets, on: &next)
        Self.set(reps, \.reps, on: &next)
        Self.set(lastSet.map { $0 == .asManyAsPossible }, \.amrapLast, on: &next)
        Self.set(target, \.target, on: &next)
        Self.set(rpe, \.rpe, on: &next)
        Self.set(scheme, \.scheme, on: &next)
        Self.set(backoffPct, \.backoffPct, on: &next)
        Self.set(miniSets, \.miniSets, on: &next)
        Self.set(pauseSeconds, \.pauseSeconds, on: &next)
        Self.set(dropPct, \.dropPct, on: &next)
        Self.set(restSeconds, \.restSeconds, on: &next)
        Self.set(stepLb, \.stepLb, on: &next)
        Self.set(progression, \.progression, on: &next)
        Self.set(warmups, \.warmups, on: &next)
        Self.set(note, \.note, on: &next)
        Self.set(bySet, \.bySet, on: &next)
        next = next.settledSets(from: prescription)
        guard let byWeek else { return next.settled(from: prescription) }
        next.byWeek = byWeek
        return next
    }

    /// Writes a field the patch names; a field it leaves out (`nil`) stays.
    private static func set<Value>(
        _ value: Value?,
        _ field: WritableKeyPath<Prescription, Value>,
        on prescription: inout Prescription
    ) {
        if let value { prescription[keyPath: field] = value }
    }
}

/// One edit to a program version, addressed by stable day and slot keys, as
/// `ChangeOp` in packages/schema/src/changes.ts.
public enum ChangeOp: Hashable, Sendable {
    case swapExercise(slotKey: String, exerciseID: String, with: PrescriptionPatch?)
    case updatePrescription(slotKey: String, set: PrescriptionPatch)
    /// `afterSlotKey` nil puts it first in the day.
    case addExercise(dayKey: String, afterSlotKey: String?, prescription: Prescription)
    case removeExercise(slotKey: String)
    case reorder(dayKey: String, slotKeys: [String])
    /// `weekday` nil leaves it; `.some(nil)` makes it "any day".
    case updateDay(dayKey: String, name: String?, weekday: Weekday??)
    case addDay(ProgramDay)
    case removeDay(dayKey: String)
    case setDeload(PlanDeload?)
    case setWeeks(Int)
    case setProgression(PlanProgression)
    /// Any days clears every weekday; set days needs a weekday for each day in the same change.
    case setSchedule(PlanSchedule)
}

/// An AI's edit to the current program: accepting it writes the next version.
public struct ProgramChange: Hashable, Sendable, Codable {
    public var programID: String
    /// The version number the AI read.
    public var baseVersion: Int
    /// The first week the change applies to. nil = next week.
    public var effectiveFromWeek: Int?
    public var changes: [ChangeOp]

    public init(programID: String, baseVersion: Int, effectiveFromWeek: Int?, changes: [ChangeOp]) {
        self.programID = programID
        self.baseVersion = baseVersion
        self.effectiveFromWeek = effectiveFromWeek
        self.changes = changes
    }

    enum CodingKeys: String, CodingKey {
        case programID = "program_id"
        case baseVersion = "base_version"
        case effectiveFromWeek = "effective_from_week"
        case changes
    }
}

/// A one-off tweak to one planned session. Accepting it makes that week's
/// override, which the session applies when it starts.
public struct SessionAdjustment: Hashable, Sendable, Codable {
    /// "2026-12-11".
    public var date: String
    public var dayKey: String?
    public var changes: [AdjustOp]

    public init(date: String, dayKey: String?, changes: [AdjustOp] = []) {
        self.date = date
        self.dayKey = dayKey
        self.changes = changes
    }

    enum CodingKeys: String, CodingKey {
        case date, changes
        case dayKey = "day_key"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        date = try container.decode(String.self, forKey: .date)
        dayKey = try container.decodeIfPresent(String.self, forKey: .dayKey)
        changes = try container.decodeIfPresent([AdjustOp].self, forKey: .changes) ?? []
    }
}
