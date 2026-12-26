// One answer from the coach's read: what holds the lifter back, the numbers
// that show it, and what was looked at and is fine. Ported from
// packages/training/src/coachAnswer.ts.

public struct CoachAnswer: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case limit
        case missed
        case gap
        case losingWeight = "losing_weight"
        case stoppingEarly = "stopping_early"
        case shortRest = "short_rest"
        case shortSleep = "short_sleep"
        case moreCardio = "more_cardio"
        case tired
        case moreSets = "more_sets"
        case newLift = "new_lift"
    }

    /// What was looked at and is fine; nil when it isn't, or was never logged.
    public struct Cleared: Codable, Hashable, Sendable {
        /// Reps left at the end of most sets.
        public var left: Double?
        public var restS: Double?
        /// Body weight's change a week.
        public var weightLbWeek: Double?
        /// Minutes asleep a night over the last two weeks.
        public var sleepMin: Double?
        /// Cardio a week over the last two weeks, in the input's own measure.
        public var cardio: Double?

        public init(
            left: Double? = nil, restS: Double? = nil, weightLbWeek: Double? = nil, sleepMin: Double? = nil,
            cardio: Double? = nil
        ) {
            self.left = left
            self.restS = restS
            self.weightLbWeek = weightLbWeek
            self.sleepMin = sleepMin
            self.cardio = cardio
        }
    }

    public var kind: Kind
    public var key: String
    public var group: MuscleGroup?
    public var muscle: Muscle?
    /// What no lift in the program does.
    public var job: MuscleJob?
    public var exerciseId: String?
    public var slotKey: String?
    /// The limit's area, in the lifter's words.
    public var area: String?
    /// The set the stuck lift has not beaten, and for how many weeks.
    public var set: GoalSet?
    public var weeks: Int?
    /// Now and suggested: sets a week, seconds of rest, pounds a week, reps left,
    /// minutes asleep, or cardio a week.
    public var from: Double?
    public var to: Double?
    public var cleared = Cleared()

    public var id: String { key }

    public init(kind: Kind, key: String) {
        self.kind = kind
        self.key = key
    }

    init(kind: Kind, key: String, about stuck: StuckLift, from: Double? = nil, to: Double? = nil) {
        self.init(kind: kind, key: key)
        group = stuck.lift.group
        exerciseId = stuck.lift.exerciseId
        slotKey = stuck.lift.slotKey
        set = stuck.set
        weeks = stuck.weeks
        self.from = from
        self.to = to
    }
}
