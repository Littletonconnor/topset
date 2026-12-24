import Contracts
import Foundation
import Training

/// One week's check-in, built on the phone with no AI: how each block goal is
/// going, the week's days and hard sets, each muscle's sets against its range,
/// and up to three highlights with their next step. A block's last week also
/// carries the next block's changes. Numbers only; the screen writes the words
/// in the lifter's unit.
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
        public var id: String { goalID }
    }

    /// A muscle group's weekly sets in the plan, against its range.
    public struct MuscleLine: Hashable, Sendable, Identifiable {
        public var group: MuscleGroup
        public var sets: Double
        public var band: Bounds
        public var answer: MuscleAnswer
        public var id: MuscleGroup { group }
    }

    public var programID: String
    public var programName: String
    public var block: Int
    public var week: Int
    public var weeks: Int
    public var firstDay: Date
    public var lastDay: Date
    public var daysDone: Int
    public var daysPlanned: Int
    public var hardSets: Double
    /// Same weights rated harder (+) or easier (−) on average; nil without a pair to compare.
    public var ratingShift: Double?
    public var goals: [GoalLine]
    public var muscles: [MuscleLine]
    public var highlights: CheckInHighlights
    /// The block's last week: the check-in also holds the next block.
    public var nextBlock: BlockCheckIn?
    /// The lifter's AI's saved check-in for this week, when it wrote one.
    public var reportID: String?
    public var reportHeadline: String?

    public var id: String { "\(programID).\(week)" }

    /// The program's own last week, whose check-in starts the next block.
    public var isLastWeek: Bool { week == weeks }

    /// Goals reached, ahead or on pace.
    public var goalsOnPace: Int {
        goals.count { line in
            guard let status = line.progress?.status else { return false }
            return status == .reached || status == .ahead || status == .onPace
        }
    }

    /// Whether any goal has enough sessions to say how it is going.
    public var hasGoalProgress: Bool { goals.contains { $0.progress != nil } }

    /// "3 of 4 goals on pace", "Both goals on pace", "4 of 4 days"; nil with nothing to count.
    public var verdict: String {
        let counted = goals.filter { $0.progress != nil }
        if counted.isEmpty {
            return String(localized: "\(daysDone) of \(daysPlanned) days")
        }
        if goalsOnPace == counted.count {
            return counted.count == 1
                ? String(localized: "Your goal is on pace") : String(localized: "Every goal on pace")
        }
        return String(localized: "\(goalsOnPace) of \(counted.count) goals on pace")
    }

    /// "Week 4 of 6 · block 2 · Dec 14–20".
    public var title: String {
        let span = Self.span(firstDay, lastDay)
        return block > 1
            ? String(localized: "Week \(week) of \(weeks) · block \(block) · \(span)")
            : String(localized: "Week \(week) of \(weeks) · \(span)")
    }

    /// "Dec 14–20", or "Dec 28 – Jan 3" across months.
    static func span(_ first: Date, _ last: Date, calendar: Calendar = .current) -> String {
        let start = first.formatted(.dateTime.month(.abbreviated).day())
        if calendar.isDate(first, equalTo: last, toGranularity: .month) {
            return "\(start)–\(last.formatted(.dateTime.day()))"
        }
        return "\(start) – \(last.formatted(.dateTime.month(.abbreviated).day()))"
    }
}
