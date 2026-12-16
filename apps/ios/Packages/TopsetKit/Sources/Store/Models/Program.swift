import Contracts
import Foundation
import SwiftData
import Training

/// A named plan for a block of weeks. One is active at a time; the rest are
/// kept under All programs. Its plan lives in versions, which are never
/// edited: every change writes the next number, so history stays true.
@Model
public final class Program {
    public enum Status: String, Codable, Sendable {
        case active
        /// Replaced by another program before it finished.
        case inactive
        case ended
    }

    /// "prg_" and a ULID.
    @Attribute(.unique) public var id: String
    public var name: String
    var goalRaw: String
    var statusRaw: String
    /// Who made version 1: "You", "Claude", "ChatGPT".
    public var origin: String
    /// The program's first day, "2026-12-16", any weekday: week 1 starts that day.
    public var startedOn: String
    public var endedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date
    @Relationship(deleteRule: .cascade, inverse: \ProgramVersion.program)
    public var versions: [ProgramVersion] = []
    /// "This week only" changes and accepted session adjustments, undone ones included.
    @Relationship(deleteRule: .cascade, inverse: \SessionOverride.program)
    public var overrides: [SessionOverride] = []

    public init(
        id: String = ProgramID().rawValue,
        name: String,
        goal: Goal,
        origin: String,
        startedOn: String,
        at date: Date = .now
    ) {
        self.id = id
        self.name = name
        goalRaw = goal.rawValue
        statusRaw = Status.active.rawValue
        self.origin = origin
        self.startedOn = startedOn
        createdAt = date
        updatedAt = date
    }

    public var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .general }
        set { goalRaw = newValue.rawValue }
    }

    public var status: Status {
        get { Status(rawValue: statusRaw) ?? .inactive }
        set { statusRaw = newValue.rawValue }
    }

    /// The live version: the highest number.
    public var current: ProgramVersion? {
        versions.max { $0.number < $1.number }
    }

    /// Versions newest first, for the Versions list.
    public var history: [ProgramVersion] {
        versions.sorted { $0.number > $1.number }
    }

    /// The overrides that apply to one day in one week, oldest first.
    public func overrides(week: Int, dayKey: String) -> [SessionOverride] {
        overrides.filter { $0.isActive && $0.week == week && $0.dayKey == dayKey }.sorted {
            $0.createdAt < $1.createdAt
        }
    }

    /// Weeks from the first day, or nil if the date can't be read.
    public var calendar: ProgramCalendar? {
        ProgramCalendar(startedOn: startedOn, weeks: current?.plan.weeks ?? 1)
    }

    /// The dates, of those given, the program has a workout on: its weekdays,
    /// within its weeks. None for a program on any days.
    public func plannedDates(_ dates: [Date]) -> Set<Date> {
        guard let plan = current?.plan, let schedule = calendar else { return [] }
        return Set(
            dates.filter { date in
                let week = schedule.week(of: date)
                return week >= 1 && week <= schedule.weeks
                    && plan.days.contains { $0.weekday == schedule.weekday(of: date) }
            })
    }
}
