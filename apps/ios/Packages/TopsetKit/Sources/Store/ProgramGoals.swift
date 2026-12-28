import Contracts
import Foundation
import Training

/// A program's goals as they stand today: each main lift's set to hit, how it
/// is going, and the day they are all due.
public struct ProgramGoals: Hashable, Sendable {
    public var goals: [ProgramGoal]
    /// The last day of the last full week, never a lighter one.
    public var by: Date
    /// Training weeks finished; before the first, a goal has no status to say.
    public var weeksDone: Int
    /// The goals' day has passed.
    public var isPast: Bool

    /// How many are hit, on pace and behind. Before the first finished week only a hit counts.
    public var tally: Tally { Tally(goals.compactMap(\.status)) }

    /// Goals by the three things the lifter reads: hit, on pace or behind.
    public struct Tally: Hashable, Sendable {
        public var hit = 0
        public var onPace = 0
        public var behind = 0

        public init(_ statuses: [GoalStatus]) {
            for status in statuses {
                switch status {
                case .reached: hit += 1
                case .ahead, .onPace: onPace += 1
                case .behind, .flat: behind += 1
                }
            }
        }

        public var isEmpty: Bool { hit + onPace + behind == 0 }
    }
}

/// One main lift's goal: the set to hit, how it is going, and the others to pick from.
public struct ProgramGoal: Hashable, Sendable, Identifiable {
    public var exerciseID: String
    public var name: String
    /// The reps a goal is suggested at: the bottom of the lift's range.
    public var reps: Int
    /// The goal set for this program; nil until the lift has a set to work one out from.
    public var current: GoalSet?
    /// How it is going; nil with no goal or no sets.
    public var progress: BlockGoalProgress?
    /// What to say about it: nil in the first week, unless it is already hit.
    public var status: GoalStatus?
    /// The day the lift first did it.
    public var hitOn: Date?
    /// The goals to pick from; nil before the lift has a set.
    public var offer: Offer?

    public var id: String { exerciseID }

    /// Easy, Challenging and Stretch, from one starting set.
    public struct Offer: Hashable, Sendable {
        /// The set the climb starts from: the lift as the program started, or now once those goals are hit.
        public var start: GoalSet
        public var choices: BlockGoals.Choices
        /// Training weeks to get there.
        public var weeks: Int
        /// Challenging is the lift's own pace, not only the smallest step up.
        public var isOwnPace: Bool
    }
}

extension Sequence<LifterGoal> {
    /// One goal for each lift: the first one made, when two phones each set one before they synced.
    public func onePerLift() -> [LifterGoal] {
        var first: [String: String] = [:]
        for goal in self {
            guard let lift = goal.exerciseID else { continue }
            first[lift] = Swift.min(first[lift] ?? goal.id, goal.id)
        }
        return filter { goal in goal.exerciseID.map { first[$0] == goal.id } ?? true }
    }
}
