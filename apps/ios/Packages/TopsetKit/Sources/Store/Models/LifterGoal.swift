import Contracts
import Foundation
import SwiftData

/// A target the lifter set for themselves, drawn by Home's Goal widget: an
/// estimated max on one lift, or a bodyweight. Sent whole when it changes.
@Model
public final class LifterGoal {
    /// "gol_…".
    @Attribute(.unique) public var id: String
    /// "e1rm" or "bodyweight".
    public var kind: String
    public var exerciseID: String?
    public var loadLb: Double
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
        self.by = by
        statusRaw = LifterGoalRecord.Status.active.rawValue
        createdAt = date
    }

    init(_ record: LifterGoalRecord, at date: Date) {
        id = record.id.rawValue
        kind = record.target.kind
        exerciseID = record.target.exerciseID
        loadLb = record.target.loadLb
        by = record.by
        statusRaw = record.status.rawValue
        reachedAt = record.reachedAt
        createdAt = date
    }

    public var status: LifterGoalRecord.Status {
        get { LifterGoalRecord.Status(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var record: LifterGoalRecord? {
        guard let id = LifterGoalID(rawValue: id) else { return nil }
        let target = LifterGoalRecord.Target(kind: kind, exerciseID: exerciseID, loadLb: loadLb)
        return LifterGoalRecord(id: id, target: target, by: by, status: status, reachedAt: reachedAt)
    }
}
