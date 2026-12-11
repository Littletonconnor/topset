import Foundation
import SwiftData
import Training

/// What Topset knows about one exercise across workouts, computed when a
/// workout finishes so the next one opens with targets already in place
/// (RFC 0008, part 4: done ahead of time).
@Model
public final class ExerciseStats {
    /// A catalog slug.
    @Attribute(.unique) public var exerciseID: String
    public var name: String
    /// The next target from the progression rule.
    public var nextLoadLb: Double?
    public var nextRepsMin: Double?
    public var nextRepsMax: Double?
    public var nextSets: Int
    /// House voice: "Hit 8, 8, 8. Adding 5 lb."
    public var because: String
    var decisionRaw: String
    /// The best estimated 1RM ever logged, and the set it came from.
    public var bestE1RMLb: Double?
    public var bestSetText: String?
    public var bestAt: Date?
    public var lastPerformedAt: Date
    /// Last time's working sets, as the training math reads them.
    public var lastSets: [SetInput]

    public init(exerciseID: String, name: String, performedAt: Date) {
        self.exerciseID = exerciseID
        self.name = name
        nextSets = StartingPlan.sets
        because = ""
        decisionRaw = NextTargetResult.Decision.firstTime.rawValue
        lastPerformedAt = performedAt
        lastSets = []
    }

    public var decision: NextTargetResult.Decision {
        get { NextTargetResult.Decision(rawValue: decisionRaw) ?? .hold }
        set { decisionRaw = newValue.rawValue }
    }

    public var nextReps: Bounds? {
        guard let nextRepsMin, let nextRepsMax else { return nil }
        return Bounds(min: nextRepsMin, max: nextRepsMax)
    }

    /// Forgets everything worked out so far, before the history is read again
    /// (after an import, or after undoing one).
    func reset() {
        nextLoadLb = nil
        nextRepsMin = nil
        nextRepsMax = nil
        nextSets = StartingPlan.sets
        because = ""
        decision = .firstTime
        bestE1RMLb = nil
        bestSetText = nil
        bestAt = nil
        lastSets = []
    }

    /// Records the result of the progression rule.
    func apply(_ target: NextTargetResult, sets: Int) {
        nextLoadLb = target.loadLb
        nextRepsMin = target.reps?.min
        nextRepsMax = target.reps?.max
        nextSets = max(1, sets + target.setsDelta)
        because = target.because
        decision = target.decision
    }
}
