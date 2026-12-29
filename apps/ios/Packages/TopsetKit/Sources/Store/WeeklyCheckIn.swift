import Contracts
import Foundation
import Training

/// How one week went, built on the phone with no AI: the workouts done, the
/// lifts that got better, how each goal is going, each muscle's sets against
/// its range and at most one thing to change. The last week also carries what
/// the program came to and the changes for running it again. With no program it
/// is a calendar week. Numbers only; the
/// screen writes the words in the lifter's unit.
public struct WeeklyCheckIn: Hashable, Sendable, Identifiable {
    /// One block goal as the check-in reads it.
    public struct GoalLine: Hashable, Sendable, Identifiable {
        public var goalID: String
        public var exerciseID: String
        public var name: String
        public var goal: GoalSet
        /// Nil before the lift has a set this block or before it.
        public var progress: BlockGoalProgress?
        /// What the workout asks for next time: the progression's target.
        public var next: GoalSet?
        /// The day the lift first did the goal; nil until it has.
        public var hitOn: Date?
        public var id: String { goalID }
    }

    /// What one lift came to over the program: the set it could do at the start and now.
    public struct LiftResult: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var start: GoalSet
        public var now: GoalSet
        /// How its goal went; nil for a lift with none.
        public var goal: BlockGoalProgress?
        public var id: String { exerciseID }

        public var isUp: Bool { now.loadLb > start.loadLb }
    }

    /// Workouts done of workouts planned.
    public struct Workouts: Hashable, Sendable {
        public var done: Int
        public var planned: Int
    }

    /// A muscle group's weekly sets in the plan, against its range.
    public struct MuscleLine: Hashable, Sendable, Identifiable {
        public var group: MuscleGroup
        public var sets: Double
        public var band: Bounds
        public var answer: MuscleAnswer
        public var id: MuscleGroup { group }

        public init(group: MuscleGroup, sets: Double, band: Bounds, answer: MuscleAnswer) {
            self.group = group
            self.sets = sets
            self.band = band
            self.answer = answer
        }
    }

    /// A big muscle a week with no program left out, beside the one it worked most.
    public struct LeftOut: Hashable, Sendable {
        public var group: MuscleGroup
        public var trained: MuscleGroup
        public var sets: Int
    }

    /// Empty for a calendar week with no program.
    public var programID: String
    public var programName: String
    public var week: Int
    public var weeks: Int
    public var firstDay: Date
    public var lastDay: Date
    public var daysDone: Int
    public var daysPlanned: Int
    /// The workouts of the whole program so far, in its last week.
    public var total: Workouts?
    /// Runs in a week with no program.
    public var runs = 0
    /// The lifts that went up this week: the best set of the weeks before, and this week's.
    public var gains: [LiftResult] = []
    public var leftOut: LeftOut?
    /// The program made this week lighter, or makes the next one lighter.
    public var isLighter = false
    public var isNextLighter = false
    /// The newest week ready to look back on, so it can say what to do next.
    public var isLatest = false
    /// The week after it is under way.
    public var isNextUnderWay = false
    public var goals: [GoalLine]
    public var muscles: [MuscleLine]
    /// The one thing holding the lifter back, with its fix; nil once answered,
    /// for an older week, or with nothing in the way.
    public var advice: CoachAdvice?
    /// The one change worth making after this week when nothing is in the way; nil once answered, for an
    /// older week, or with nothing to change.
    public var suggestion: CheckInHighlight?
    /// A bigger question Topset has, asked in place of the suggestion: new maxes, a lighter week, what comes after
    /// six weeks of extra sets, the number of sets to go back to, or a weight goal. One a week; nil once answered.
    public var change: WeekChange?
    /// Nothing needs changing: the lift that went up, and what else is fine. Nil with an answer or a suggestion.
    public var steady: CoachSteady?
    /// The nights, cardio and body weight behind either answer.
    public var proof: WeekProof?
    /// Each main lift from start to now, while the program is in its last week.
    public var results: [LiftResult] = []
    /// While the program is in its last week: running it again, and the changes for it.
    public var nextBlock: BlockCheckIn?
    /// The lifter's AI's saved check-in for this week, when it wrote one.
    public var reportID: String?
    public var reportHeadline: String?

    public var id: String { "\(programID).\(week)" }

    public var hasProgram: Bool { !programID.isEmpty }

    /// The program is in its last week: the question is what comes next, not how the week went.
    public var asksWhatsNext: Bool { nextBlock != nil }

    /// Goals reached, ahead or on pace.
    public var goalsOnPace: Int {
        goals.count { line in
            guard let status = line.progress?.status else { return false }
            return status == .reached || status == .ahead || status == .onPace
        }
    }

    /// Goals with enough sessions to say how they are going.
    public var goalsCounted: Int { goals.count { $0.progress != nil } }
}
