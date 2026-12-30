import Contracts
import Foundation
import SwiftData
import Synchronization
import Training

/// A named plan for a block of weeks. One is active at a time; the rest are
/// kept under All programs. Its plan lives in versions, which are never
/// edited: every change writes the next number, so history stays true.
@Model
public final class Program {
    public enum Status: String, Codable, Sendable {
        case active
        /// Starts on a later day, while the program running now keeps going until then.
        case waiting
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
    /// Each time it picked up again after a stop, as JSON. Read through `resumes`.
    var resumesData: Data?
    /// The first phase's program id, on every phase of a longer program; nil for a program with one.
    var phaseSeries: String?
    var phaseNumber: Int?
    var phaseCount: Int?
    var phaseName: String?
    /// The code in the link that sends this program to a friend, made on this phone the first time it is sent.
    var linkCode: String?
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

    /// Running, or accepted and waiting for its first day.
    public var isInUse: Bool { status == .active || status == .waiting }

    /// The live version: the highest number.
    public var current: ProgramVersion? {
        versions.max { $0.number < $1.number }
    }

    /// Versions newest first, for the Versions list.
    public var history: [ProgramVersion] {
        versions.sorted { $0.number > $1.number }
    }

    /// The overrides that apply to one day in one week, oldest first. An easy
    /// week takes none made for the week it stands in for.
    public func overrides(week: Int, dayKey: String) -> [SessionOverride] {
        let since = resumesData == nil ? nil : calendar?.easyStart(week: week)
        return overrides.filter {
            $0.isActive && $0.week == week && $0.dayKey == dayKey && $0.createdAt >= since ?? .distantPast
        }.sorted {
            $0.createdAt < $1.createdAt
        }
    }

    /// Each time it picked up again after a stop, oldest first: week 3 again
    /// from the day it resumed. Empty for a program that ran straight through.
    /// Decoded once per change: screens read `calendar` many times a render.
    public var resumes: [ProgramResume] {
        get {
            resumesData.map(ResumeCache.resumes(from:)) ?? []
        }
        set { resumesData = newValue.isEmpty ? nil : Diagnostics.attempt { try JSONEncoder().encode(newValue) } }
    }

    /// Weeks from the first day, or nil if the date can't be read.
    public var calendar: ProgramCalendar? {
        ProgramCalendar(startedOn: startedOn, weeks: current?.plan.weeks ?? 1, resumes: resumes)
    }

    /// The dates, of those given, the program has a workout on: its weekdays,
    /// within its weeks, with that week's rest and moved days. None for a program on any days.
    public func plannedDates(_ dates: [Date]) -> Set<Date> {
        guard let plan = current?.plan, let schedule = calendar, !ProgramCalendar.runsOnAnyDays(plan.days) else {
            return []
        }
        let changes = weekChanges
        return Set(dates.filter { schedule.plans($0, days: plan.days, changes: changes) })
    }

    /// What each week changed, by its days, read once for all the dates asked about.
    public var weekChanges: [ProgramCalendar.WeekDay: DatedChange.Kind] {
        let changed = Set(
            overrides.filter(\.isActive).map { ProgramCalendar.WeekDay(week: $0.week, dayKey: $0.dayKey) })
        return changed.reduce(into: [:]) { kinds, day in
            let changes = overrides(week: day.week, dayKey: day.dayKey).flatMap(\.changes)
            if !changes.isEmpty { kinds[day] = DatedChange.kind(of: changes) }
        }
    }
}

/// Resumes decoded by their JSON, so the same bytes are decoded once however
/// often a screen reads a program's calendar. Held behind a lock, so any thread may read it.
private enum ResumeCache {
    static let decoded = Mutex<[Data: [ProgramResume]]>([:])

    static func resumes(from data: Data) -> [ProgramResume] {
        if let known = decoded.withLock({ $0[data] }) { return known }
        let items = Diagnostics.attempt { try JSONDecoder().decode([ProgramResume].self, from: data) } ?? []
        decoded.withLock { cache in
            // A lifter has a handful of programs; the cap only keeps a long session's edits from piling up.
            if cache.count >= 64 { cache.removeAll() }
            cache[data] = items
        }
        return items
    }
}
