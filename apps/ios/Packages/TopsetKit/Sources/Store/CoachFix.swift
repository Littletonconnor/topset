import Contracts

/// What one tap does about the coach's answer: the edits to the program, the
/// days they land on and the time they add. Rest already set long enough, and
/// a weight to gain and an earlier night change nothing in the program and carry no edits; a week of
/// fewer leg sets is worked out when it is taken.
public struct CoachFix: Codable, Hashable, Sendable {
    public enum Step: Codable, Hashable, Sendable {
        /// Another lift in this one's place.
        case swap(to: String)
        /// A lift the program didn't have.
        case addLift(Prescription)
        /// More sets of the lifts already there.
        case addSets(Int)
        /// Every set of the muscle taken closer to its limit.
        case pushHarder
        /// Seconds between sets of the lift.
        case restLonger(Int)
        case lighterWeek
        case gainWeight
        /// In bed earlier, up at the same time.
        case sleepEarlier(Bedtime)
        /// This week's leg lifts at this many sets each, at the same weights.
        case fewerLegSets(Int)
    }

    /// A program day the fix changes.
    public struct Day: Codable, Hashable, Sendable {
        public var name: String
        /// Nil in a program on any days.
        public var weekday: Weekday?

        public init(name: String, weekday: Weekday?) {
            self.name = name
            self.weekday = weekday
        }
    }

    public var step: Step
    /// The lift a swap takes out.
    public var replaced: String?
    public var changes: [ChangeOp] = []
    public var days: [Day] = []
    /// Minutes added to each of those days.
    public var minutes = 0

    public init(_ step: Step) {
        self.step = step
    }
}
