// Block goals: one set to hit on each main lift by a block's end, such as
// 260 × 5. Topset suggests each from the lift's pace, the lifter changes any
// of them, and every weekly check-in says how each is going. Underneath, a
// goal and the lifter's sets are compared by e1RM, so a 270 × 3 counts toward
// 260 × 5; the lifter only ever reads sets. Ported from
// packages/training/src/blockGoals.ts; both run block-goals.json.

/// A set to hit: its reps all out.
public struct GoalSet: Codable, Hashable, Sendable {
    public var loadLb: Double
    public var reps: Int

    public init(loadLb: Double, reps: Int) {
        self.loadLb = loadLb
        self.reps = reps
    }

    /// Its e1RM: the reps all out.
    public var e1rm: Double { E1RM.epley(loadLb: loadLb, reps: reps, rir: 0) }
}

public enum GoalStatus: String, Codable, Hashable, Sendable {
    case reached, ahead
    case onPace = "on_pace"
    case behind, flat
}

/// How one goal is going.
public struct BlockGoalProgress: Codable, Hashable, Sendable {
    public var status: GoalStatus
    /// The best e1RM as a set at the goal's reps.
    public var now: GoalSet
    /// Pounds between now and the goal at the goal's reps; 0 once reached.
    public var toGoLb: Double
    /// 0 at the start to 1 at the goal, to the hundredth, for the bar.
    public var share: Double
    /// Whole weeks behind where the lift should be by now; 0 unless behind.
    public var weeksBehind: Int
    /// Where the lift ends at its pace, as a set at the goal's reps; nil without a pace.
    public var projected: GoalSet?
}

public enum BlockGoals {
    /// Within this share of a goal's e1RM of where the lift should be by now, it is on pace.
    public static let onPaceShare = 0.01
    /// A suggested goal is at least this many load steps above where the lift starts.
    public static let minGoalSteps = 1.0
    /// An easy goal asks for this share of the suggested climb.
    public static let easyShare = 0.6
    /// A stretch goal asks for this share of it.
    public static let stretchShare = 1.4
    /// Goals are suggested for sets of this many reps at most.
    public static let maxGoalReps = 10

    /// The set `e1rm` is worth at `reps` all out, rounded down to the step.
    public static func setAt(_ e1rmLb: Double, reps: Int, stepLb: Double) -> GoalSet {
        let step = stepLb > 0 ? stepLb : 5
        let load = (E1RM.loadForReps(e1rmLb: e1rmLb, reps: reps, rir: 0) / step + 1e-9).rounded(.down) * step
        return GoalSet(loadLb: Swift.max(0, load), reps: reps)
    }

    public struct SuggestInput: Codable, Hashable, Sendable {
        /// The lift's best e1RM when the block starts.
        public var startMaxLb: Double
        /// The lift's pace, pounds of e1RM a week; nil or under zero suggests the smallest step up.
        public var lbPerWeek: Double?
        /// Training weeks in the block, lighter weeks left out.
        public var weeks: Int
        /// The bottom of the lift's rep range, or its reps.
        public var reps: Int
        public var stepLb: Double

        public init(startMaxLb: Double, lbPerWeek: Double?, weeks: Int, reps: Int, stepLb: Double) {
            self.startMaxLb = startMaxLb
            self.lbPerWeek = lbPerWeek
            self.weeks = weeks
            self.reps = reps
            self.stepLb = stepLb
        }
    }

    /// The goal Topset suggests: the start projected to the block's end at the lift's pace, at least one step up.
    public static func suggest(_ input: SuggestInput) -> GoalSet {
        let reps = Swift.min(maxGoalReps, Swift.max(1, input.reps))
        let gain = Swift.max(0, input.lbPerWeek ?? 0) * Double(Swift.max(0, input.weeks))
        let start = setAt(input.startMaxLb, reps: reps, stepLb: input.stepLb)
        let projected = setAt(input.startMaxLb + gain, reps: reps, stepLb: input.stepLb)
        let floor = start.loadLb + minGoalSteps * (input.stepLb > 0 ? input.stepLb : 5)
        return GoalSet(loadLb: Swift.max(projected.loadLb, floor), reps: reps)
    }

    /// The three goals to pick from: the suggestion, and a smaller and a bigger climb.
    public struct Choices: Codable, Hashable, Sendable {
        /// Nil when the suggestion is already the smallest step up.
        public var easy: GoalSet?
        /// What Topset suggests.
        public var challenging: GoalSet
        public var stretch: GoalSet
    }

    /// The suggestion with a smaller and a bigger climb either side, in whole load steps.
    public static func choices(_ input: SuggestInput) -> Choices {
        let challenging = suggest(input)
        let step = input.stepLb > 0 ? input.stepLb : 5
        let start = setAt(input.startMaxLb, reps: challenging.reps, stepLb: step).loadLb
        let steps = roundHalfUp((challenging.loadLb - start) / step)
        let easy = Swift.max(minGoalSteps, roundHalfUp(steps * easyShare))
        let stretch = Swift.max(steps + 1, roundHalfUp(steps * stretchShare))
        func above(_ count: Double) -> GoalSet { GoalSet(loadLb: start + count * step, reps: challenging.reps) }
        return Choices(easy: easy < steps ? above(easy) : nil, challenging: challenging, stretch: above(stretch))
    }

    public struct ProgressInput: Codable, Hashable, Sendable {
        public var goal: GoalSet
        public var startMaxLb: Double
        /// The best e1RM since the block started, or the start when there is none yet.
        public var nowMaxLb: Double
        /// Training weeks done and in all, lighter weeks left out.
        public var weeksDone: Int
        public var weeks: Int
        public var lbPerWeek: Double?
        /// The lift has stalled: its pace at or under zero for 3 sessions.
        public var stalled: Bool
        public var stepLb: Double

        public init(
            goal: GoalSet, startMaxLb: Double, nowMaxLb: Double, weeksDone: Int, weeks: Int,
            lbPerWeek: Double?, stalled: Bool, stepLb: Double
        ) {
            self.goal = goal
            self.startMaxLb = startMaxLb
            self.nowMaxLb = nowMaxLb
            self.weeksDone = weeksDone
            self.weeks = weeks
            self.lbPerWeek = lbPerWeek
            self.stalled = stalled
            self.stepLb = stepLb
        }
    }

    /// How one goal is going, in the same order as goalProgress in TypeScript.
    public static func progress(_ input: ProgressInput) -> BlockGoalProgress {
        let goal = input.goal.e1rm
        let now = setAt(input.nowMaxLb, reps: input.goal.reps, stepLb: input.stepLb)
        let span = goal - input.startMaxLb
        let share = span <= 0 ? 1 : Swift.min(1, Swift.max(0, (input.nowMaxLb - input.startMaxLb) / span))
        let toGo = Swift.max(0, input.goal.loadLb - now.loadLb)
        let weeks = Double(Swift.max(1, input.weeks))
        let done = Swift.min(weeks, Double(Swift.max(0, input.weeksDone)))
        let expected = input.startMaxLb + (span * done) / weeks
        let weekly = span / weeks
        let projected = input.lbPerWeek.map {
            setAt(input.nowMaxLb + Swift.max(0, $0) * (weeks - done), reps: input.goal.reps, stepLb: input.stepLb)
        }
        var result = BlockGoalProgress(
            status: .onPace, now: now, toGoLb: toGo, share: roundHalfUp(share * 100) / 100, weeksBehind: 0,
            projected: projected)
        let band = goal * onPaceShare
        if input.nowMaxLb >= goal {
            result.status = .reached
            result.toGoLb = 0
        } else if input.stalled {
            result.status = .flat
        } else if input.nowMaxLb > expected + band {
            result.status = .ahead
        } else if input.nowMaxLb < expected - band {
            result.status = .behind
            result.weeksBehind = weekly <= 0 ? 1 : Swift.max(1, Int(roundHalfUp((expected - input.nowMaxLb) / weekly)))
        }
        return result
    }
}
