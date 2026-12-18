import Contracts
import Foundation
import SwiftData

/// A target the lifter set for themselves: an estimated max on one lift or a
/// bodyweight, drawn by Home's Goal widget, or a block's goal, a set to hit
/// on one lift by the block's end, read by the weekly check-in. Sent whole
/// when it changes.
@Model
public final class LifterGoal {
    /// "gol_…".
    @Attribute(.unique) public var id: String
    /// "e1rm", "bodyweight" or "lift_set".
    public var kind: String
    public var exerciseID: String?
    public var loadLb: Double
    /// A block goal's reps, all out.
    public var reps: Int?
    /// The program whose block a goal belongs to.
    public var programID: String?
    /// "2027-03-01", or nil for no date.
    public var by: String?
    var statusRaw: String
    public var reachedAt: Date?
    public var createdAt: Date

    init(target: LifterGoalRecord.Target, by: String?, at date: Date) {
        id = LifterGoalID().rawValue
        kind = target.kind
        exerciseID = target.exerciseID
        loadLb = target.loadLb
        reps = target.reps
        programID = target.programID
        self.by = by
        statusRaw = LifterGoalRecord.Status.active.rawValue
        createdAt = date
    }

    init(_ record: LifterGoalRecord, at date: Date) {
        id = record.id.rawValue
        kind = record.target.kind
        exerciseID = record.target.exerciseID
        loadLb = record.target.loadLb
        reps = record.target.reps
        programID = record.target.programID
        by = record.by
        statusRaw = record.status.rawValue
        reachedAt = record.reachedAt
        createdAt = date
    }

    /// A block's goal, which the check-in reads and Home's Goal widget leaves out.
    public var isBlockGoal: Bool { kind == LifterGoalRecord.Target.liftSet }

    public var status: LifterGoalRecord.Status {
        get { LifterGoalRecord.Status(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var record: LifterGoalRecord? {
        guard let id = LifterGoalID(rawValue: id) else { return nil }
        let target = LifterGoalRecord.Target(
            kind: kind, exerciseID: exerciseID, loadLb: loadLb, reps: reps, programID: programID)
        return LifterGoalRecord(id: id, target: target, by: by, status: status, reachedAt: reachedAt)
    }
}
