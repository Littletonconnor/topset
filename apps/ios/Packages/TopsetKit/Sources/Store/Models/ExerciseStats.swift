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
    /// The first sets that go a step heavier than `nextLoadLb`: how many, at what load, for how many reps.
    var nextFirstSets: Int?
    var nextFirstLoadLb: Double?
    var nextFirstRepsMin: Double?
    var nextFirstRepsMax: Double?
    /// The set that aims for one more rep, counted from 0.
    var nextOneMore: Int?
    /// The next time and distance, for holds, carries and cardio.
    public var nextSecondsMin: Double?
    public var nextSecondsMax: Double?
    public var nextMetresMin: Double?
    public var nextMetresMax: Double?
    /// House voice: "Hit 8, 8, 8. Adding 5 lb."
    public var because: String
    var decisionRaw: String
    /// The best estimated 1RM ever logged, and the set it came from.
    public var bestE1RMLb: Double?
    /// The best set in words, as earlier builds saved it in the unit of that day. Read `bestSet`.
    var bestSetText: String?
    /// The best set itself, in pounds, so it reads in the lifter's unit today.
    var bestSetLoadLb: Double?
    var bestSetReps: Int?
    var bestSetRpe: Double?
    public var bestAt: Date?
    public var lastPerformedAt: Date
    /// Last time's working sets, as the training math reads them.
    public var lastSets: [SetInput]
    /// The last workout that found this lift stalled (3 sessions with no
    /// e1RM gain); nil once it sets a best again. Two lifts stalled in one
    /// week offer an early deload.
    public var stalledAt: Date?
    /// The steps of the stack this lift is done on, once its sets show them; nil goes by the gym's own step.
    var stackStepLb: Double?
    var stackBaseLb: Double?
    /// When the lifter last answered an early deload that named this lift,
    /// taken or not. The lift waits two weeks before it counts again.
    public var stallAnsweredAt: Date?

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

    /// The sets that differ from the rest next time, on a lift that climbs one set at a time.
    public var nextClimb: Climb {
        get {
            guard let nextFirstSets, let nextFirstLoadLb, let nextFirstRepsMin, let nextFirstRepsMax else {
                return Climb(oneMore: nextOneMore)
            }
            let reps = Bounds(min: nextFirstRepsMin, max: nextFirstRepsMax)
            return Climb(
                firstSets: FirstSets(sets: nextFirstSets, loadLb: nextFirstLoadLb, reps: reps), oneMore: nextOneMore)
        }
        set {
            nextFirstSets = newValue.firstSets?.sets
            nextFirstLoadLb = newValue.firstSets?.loadLb
            nextFirstRepsMin = newValue.firstSets?.reps.min
            nextFirstRepsMax = newValue.firstSets?.reps.max
            nextOneMore = newValue.oneMore
        }
    }

    /// The next time and distance, or nil for a lift counted in reps.
    public var nextMeasure: MeasureRange? {
        let seconds = nextSecondsMin.map { Bounds(min: $0, max: nextSecondsMax ?? $0) }
        let metres = nextMetresMin.map { Bounds(min: $0, max: nextMetresMax ?? $0) }
        return seconds == nil && metres == nil ? nil : MeasureRange(seconds: seconds, distanceM: metres)
    }

    /// The steps of the stack this lift is done on, as its sets show them.
    var stack: WeightStack? {
        get { stackStepLb.map { WeightStack(stepLb: $0, baseLb: stackBaseLb ?? 0) } }
        set {
            stackStepLb = newValue?.stepLb
            stackBaseLb = newValue?.baseLb
        }
    }

    /// The best set's weight, in pounds.
    public var bestLoadLb: Double? { bestSetLoadLb }

    /// The best set's reps.
    public var bestReps: Int? { bestSetReps }

    /// "185 × 8 @ 8", the best set in the lifter's unit.
    public var bestSet: String? {
        guard let bestSetReps else {
            return bestSetText.map { SavedSetText.current($0, e1rmLb: bestE1RMLb) }
        }
        return PersonalBest.setText(
            SetInput(type: .working, loadLb: bestSetLoadLb, reps: bestSetReps, rpe: bestSetRpe))
    }

    /// Keeps the set the best came from, or forgets it.
    func setBest(_ set: SetInput?) {
        bestSetText = nil
        bestSetLoadLb = set?.loadLb
        bestSetReps = set?.reps
        bestSetRpe = set?.rpe
    }

    /// Forgets everything worked out so far, before the history is read again
    /// (after an import, or after undoing one).
    func reset() {
        nextLoadLb = nil
        nextRepsMin = nil
        nextRepsMax = nil
        nextClimb = Climb()
        nextSecondsMin = nil
        nextSecondsMax = nil
        nextMetresMin = nil
        nextMetresMax = nil
        nextSets = StartingPlan.sets
        because = ""
        decision = .firstTime
        bestE1RMLb = nil
        setBest(nil)
        bestAt = nil
        lastSets = []
        stalledAt = nil
        stallAnsweredAt = nil
        stack = nil
    }

    /// Records the result of the progression rule.
    func apply(_ target: NextTargetResult, sets: Int) {
        nextLoadLb = target.loadLb
        nextRepsMin = target.reps?.min
        nextRepsMax = target.reps?.max
        nextClimb = Climb(firstSets: target.firstSets, oneMore: target.oneMore)
        nextSecondsMin = target.seconds?.min
        nextSecondsMax = target.seconds?.max
        nextMetresMin = target.distanceM?.min
        nextMetresMax = target.distanceM?.max
        nextSets = max(1, sets + target.setsDelta)
        because = target.because
        decision = target.decision
    }
}
