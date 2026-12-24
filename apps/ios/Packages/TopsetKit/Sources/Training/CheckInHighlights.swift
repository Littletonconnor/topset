// What a weekly check-in leads with. Eight rules, in a fixed order: the four
// that can change the program first, then what happened. The check-in shows
// the top three the lifter has not seen; one seen last week comes back only
// when its key changed. Highlights carry ids and numbers, never words: the
// screen writes them in the lifter's unit. Ported from
// packages/training/src/checkInHighlights.ts; both run check-in.json.

public struct CheckInHighlight: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case goalBehind = "goal_behind"
        case muscleAdd = "muscle_add"
        case ratingsHarder = "ratings_harder"
        case muscleRemove = "muscle_remove"
        case stalled
        case shortWeek = "short_week"
        case record
        case goalReachedEarly = "goal_reached_early"
    }

    public enum Action: String, Codable, Hashable, Sendable {
        case goalHelp = "goal_help"
        case changeSets = "change_sets"
        case lighterWeek = "lighter_week"
        case addWeek = "add_week"
        case raiseGoal = "raise_goal"
    }

    public var kind: Kind
    public var key: String
    public var exerciseId: String?
    public var group: MuscleGroup?
    /// The set it is about: a goal, a record, or a stall's next set.
    public var set: GoalSet?
    /// Sets a week now and suggested, for a muscle.
    public var from: Double?
    public var to: Double?
    /// Weeks behind, RPE harder, or days done.
    public var count: Int?
    public var action: Action?
    public var seen: Bool

    public var id: String { key }

    /// Rules 1–4 can change the program; the rest say what happened.
    public var asksForDecision: Bool {
        switch kind {
        case .goalBehind, .muscleAdd, .ratingsHarder, .muscleRemove: true
        case .stalled, .shortWeek, .record, .goalReachedEarly: false
        }
    }

    init(
        kind: Kind, key: String, exerciseId: String? = nil, group: MuscleGroup? = nil, set: GoalSet? = nil,
        from: Double? = nil, to: Double? = nil, count: Int? = nil, action: Action? = nil
    ) {
        self.kind = kind
        self.key = key
        self.exerciseId = exerciseId
        self.group = group
        self.set = set
        self.from = from
        self.to = to
        self.count = count
        self.action = action
        self.seen = false
    }
}

public struct CheckInInput: Codable, Hashable, Sendable {
    public struct Goal: Codable, Hashable, Sendable {
        public var exerciseId: String
        public var goal: GoalSet
        public var status: GoalStatus
        public var weeksBehind: Int
        /// Check-ins in a row, this one included, that found it behind.
        public var behindCheckIns: Int
        public var projected: GoalSet?

        public init(
            exerciseId: String, goal: GoalSet, status: GoalStatus, weeksBehind: Int, behindCheckIns: Int,
            projected: GoalSet?
        ) {
            self.exerciseId = exerciseId
            self.goal = goal
            self.status = status
            self.weeksBehind = weeksBehind
            self.behindCheckIns = behindCheckIns
            self.projected = projected
        }
    }

    public struct Muscle: Codable, Hashable, Sendable {
        public var group: MuscleGroup
        public var sets: Double
        public var answer: MuscleAnswer

        public init(group: MuscleGroup, sets: Double, answer: MuscleAnswer) {
            self.group = group
            self.sets = sets
            self.answer = answer
        }
    }

    public struct Stall: Codable, Hashable, Sendable {
        public var exerciseId: String
        public var next: GoalSet

        public init(exerciseId: String, next: GoalSet) {
            self.exerciseId = exerciseId
            self.next = next
        }
    }

    public struct Record: Codable, Hashable, Sendable {
        public var exerciseId: String
        public var loadLb: Double
        public var reps: Int

        public init(exerciseId: String, loadLb: Double, reps: Int) {
            self.exerciseId = exerciseId
            self.loadLb = loadLb
            self.reps = reps
        }
    }

    public var goals: [Goal] = []
    public var muscles: [Muscle] = []
    /// Per lift, this week's rating minus the rating at the same load × reps before.
    public var ratingShifts: [Double] = []
    public var stalls: [Stall] = []
    public var records: [Record] = []
    public var daysDone = 0
    public var daysPlanned = 0
    /// Weeks in a row, this one included, with fewer days than planned.
    public var shortWeeks = 0
    /// Training weeks left in the block after this one.
    public var weeksLeft = 0
    public var seen: [String] = []

    public init() {}
}

public struct CheckInHighlights: Codable, Hashable, Sendable {
    /// Every highlight, in rule order.
    public var all: [CheckInHighlight]
    /// The first three the lifter has not seen.
    public var top: [CheckInHighlight]

    public static let topCount = 3
    public static let behindCheckIns = 2
    public static let harderRPE = 1.0
    public static let harderLifts = 2
    public static let shortWeeksForExtra = 2
    public static let earlyWeeksLeft = 2

    public static func of(_ input: CheckInInput) -> CheckInHighlights {
        var drafts: [CheckInHighlight] = []
        var early: [CheckInHighlight] = []
        for goal in input.goals {
            if goal.status == .behind, goal.behindCheckIns >= behindCheckIns {
                drafts.append(
                    CheckInHighlight(
                        kind: .goalBehind, key: "goal_behind:\(goal.exerciseId):\(goal.weeksBehind)",
                        exerciseId: goal.exerciseId, set: goal.goal, count: goal.weeksBehind, action: .goalHelp))
            }
            if goal.status == .reached, input.weeksLeft >= earlyWeeksLeft {
                let higher = (goal.projected?.loadLb ?? 0) > goal.goal.loadLb
                early.append(
                    CheckInHighlight(
                        kind: .goalReachedEarly, key: "goal_reached_early:\(goal.exerciseId):\(key(goal.goal))",
                        exerciseId: goal.exerciseId, set: goal.goal, action: higher ? .raiseGoal : nil))
            }
        }
        drafts += muscles(input, .add)
        drafts += ratings(input)
        drafts += muscles(input, .remove)
        drafts += input.stalls.map {
            CheckInHighlight(
                kind: .stalled, key: "stalled:\($0.exerciseId):\(key($0.next))", exerciseId: $0.exerciseId, set: $0.next
            )
        }
        if input.daysPlanned > 0, input.daysDone < input.daysPlanned {
            let extra = input.shortWeeks >= shortWeeksForExtra && input.weeksLeft > 0
            drafts.append(
                CheckInHighlight(
                    kind: .shortWeek, key: "short_week:\(input.shortWeeks):\(input.daysDone)", count: input.daysDone,
                    action: extra ? .addWeek : nil))
        }
        drafts += input.records.map {
            let set = GoalSet(loadLb: $0.loadLb, reps: $0.reps)
            return CheckInHighlight(
                kind: .record, key: "record:\($0.exerciseId):\(key(set))", exerciseId: $0.exerciseId, set: set)
        }
        drafts += early
        let seen = Set(input.seen)
        let all = drafts.map { draft in
            var highlight = draft
            highlight.seen = seen.contains(draft.key)
            return highlight
        }
        return CheckInHighlights(all: all, top: Array(all.filter { !$0.seen }.prefix(topCount)))
    }

    /// A set as it appears in a key: 245x6.
    static func key(_ set: GoalSet) -> String {
        "\(decimalText(set.loadLb))x\(set.reps)"
    }

    static func muscles(_ input: CheckInInput, _ answer: MuscleAnswer) -> [CheckInHighlight] {
        input.muscles.compactMap { muscle in
            guard muscle.answer == answer, let band = PeriodVolume.groupTargets[muscle.group] else { return nil }
            let to =
                answer == .add
                ? Swift.min(muscle.sets + BlockVolume.step, band.max)
                : Swift.max(muscle.sets - BlockVolume.step, band.min)
            // Already past that end of the band: the clamp would turn the change around.
            guard answer == .add ? to > muscle.sets : to < muscle.sets else { return nil }
            let kind: CheckInHighlight.Kind = answer == .add ? .muscleAdd : .muscleRemove
            return CheckInHighlight(
                kind: kind, key: "\(kind.rawValue):\(muscle.group.rawValue):\(decimalText(muscle.sets))",
                group: muscle.group, from: muscle.sets, to: to, action: .changeSets)
        }
    }

    static func ratings(_ input: CheckInInput) -> [CheckInHighlight] {
        let shifts = input.ratingShifts
        guard shifts.count >= harderLifts else { return [] }
        let mean = shifts.reduce(0, +) / Double(shifts.count)
        guard mean >= harderRPE, shifts.filter({ $0 > 0 }).count >= harderLifts else { return [] }
        let rounded = Int(roundHalfUp(mean))
        return [
            CheckInHighlight(
                kind: .ratingsHarder, key: "ratings_harder:\(rounded)", count: rounded,
                action: input.weeksLeft > 0 ? .lighterWeek : nil)
        ]
    }
}
