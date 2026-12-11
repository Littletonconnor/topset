import Foundation
import Training

/// What a finished workout showed: the summary screen's content.
public struct WorkoutResult: Hashable, Sendable {
    public struct Best: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var best: PersonalBest
        public var id: String { exerciseID }
    }

    public struct NextTime: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var loadLb: Double?
        /// "Hit 8, 8, 8. Adding 5 lb."
        public var because: String
        public var decision: NextTargetResult.Decision
        public var id: String { exerciseID }

        /// True when the weight goes up or down, which the summary shows in accent.
        public var changesLoad: Bool { decision == .addLoad || decision == .drop || decision == .deload }
    }

    public var workoutID: String
    public var name: String
    public var startedAt: Date
    public var figures: WorkoutFigures
    /// "+6% vs last", against the last finished workout with the same name.
    public var tonnageChange: String?
    public var bests: [Best]
    public var nextTimes: [NextTime]
}
