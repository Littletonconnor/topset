import Contracts
import Foundation

/// Where a running workout sits in the program: which program, which day,
/// which week. What a change mid-workout "from now on" saves against, and
/// what Ask your AI names. Nil for a workout started without a program.
public struct WorkoutPlan: Hashable, Sendable {
    public let programID: String
    public let dayKey: String
    public let dayName: String
    /// The program week the workout falls in.
    public let week: Int
    /// The program's last week.
    public let lastWeek: Int
    public let weekday: Weekday?
    /// The workout's day, at midnight here.
    public let date: Date
    /// Slot keys of the day as the current version plans it, in order.
    public let slotKeys: [String]

    public init(
        programID: String, dayKey: String, dayName: String, week: Int, lastWeek: Int, weekday: Weekday?,
        date: Date, slotKeys: [String]
    ) {
        self.programID = programID
        self.dayKey = dayKey
        self.dayName = dayName
        self.week = week
        self.lastWeek = lastWeek
        self.weekday = weekday
        self.date = date
        self.slotKeys = slotKeys
    }

    /// "Weeks 3–8 · every Wednesday": what a change from now on touches.
    public var fromNowOn: String {
        PlanText.weeks(from: week, to: lastWeek) + (weekday.map { " · every \($0.name)" } ?? "")
    }

    /// The same, inside a sentence: "weeks 3–8 · every Wednesday".
    public var fromNowOnInline: String {
        fromNowOn.prefix(1).lowercased() + fromNowOn.dropFirst()
    }

    /// A slot can leave the day only while another stays in it.
    public var canRemoveSlot: Bool { slotKeys.count > 1 }
}
