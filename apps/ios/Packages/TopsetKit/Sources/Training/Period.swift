// Turns the MCP Period names into local date spans, so models never do date
// math. A block is a program run, and its weeks start on its first day, so a
// program started on a Sunday runs Sunday to Saturday. Outside a block, weeks
// are calendar weeks, Monday to Sunday.
// Ported from packages/training/src/periods.ts.

public struct Span: Codable, Hashable, Sendable {
    public var label: String
    public var from: String
    public var to: String

    public init(label: String, from: String, to: String) {
        self.label = label
        self.from = from
        self.to = to
    }
}

/// A period compared against, and what an e1RM change is measured against.
public struct CompareSpan: Codable, Hashable, Sendable {
    public enum Versus: String, Codable, Sendable {
        case priorWeek = "prior week"
        case priorPeriod = "prior period"
        case blockStart = "block start"
    }

    public var label: String
    public var from: String
    public var to: String
    public var vs: Versus
}

/// One time a stopped program picked up again: the last day it ran, the day
/// it resumed and the program week it resumed at.
public struct BlockResume: Codable, Hashable, Sendable {
    public var stoppedOn: String
    public var resumedOn: String
    public var week: Int

    public init(stoppedOn: String, resumedOn: String, week: Int) {
        self.stoppedOn = stoppedOn
        self.resumedOn = resumedOn
        self.week = week
    }
}

/// A program run: its first day (any weekday), its length in weeks and its
/// deload weeks, and each time it picked up again after a stop. A resumed
/// program runs in pieces: week 3 again from the day it resumed, and the days
/// it was stopped belong to no week. Ported from packages/training/src/blockRuns.ts.
public struct BlockInput: Codable, Hashable, Sendable {
    public var start: String
    public var weeks: Int
    public var deloadWeeks: [Int]
    public var resumes: [BlockResume]?
    /// The last day it ran, once it was stopped or replaced; its later weeks never happened.
    public var endedOn: String?

    /// One stretch of weeks: week `week` starts on `from`, through `until`.
    struct Run {
        let from: String
        let week: Int
        let until: String?
    }

    var runs: [Run] {
        var runs: [Run] = []
        var from = start
        var week = 1
        for resume in (resumes ?? []).sorted(by: { $0.resumedOn < $1.resumedOn }) {
            runs.append(Run(from: from, week: week, until: resume.stoppedOn))
            from = resume.resumedOn
            week = resume.week
        }
        runs.append(Run(from: from, week: week, until: nil))
        return runs
    }

    /// The run a date falls in: nil before the first day, or between a stop and the next resume.
    func run(of localDate: String) -> Run? {
        guard let run = runs.last(where: { localDate >= $0.from }) else { return nil }
        if let until = run.until, localDate > until { return nil }
        return run
    }

    public var end: String {
        let last = runs.last ?? Run(from: start, week: 1, until: nil)
        let planned = LocalDay.adding(7 * (weeks - last.week + 1) - 1, to: last.from)
        return min(planned, endedOn ?? planned)
    }

    /// Week 1, 2 … of the block a date falls in, or nil outside it, while it was stopped or once it ended.
    public func week(of localDate: String) -> Int? {
        if let endedOn, localDate > endedOn { return nil }
        guard let run = run(of: localDate) else { return nil }
        let days = LocalDay.daysBetween(run.from, localDate)
        let week = Int((Double(days) / 7).rounded(.down)) + run.week
        return week > weeks ? nil : week
    }

    /// The first day of a date's program week; outside a run, weeks keep the first day's weekday.
    public func weekStart(_ localDate: String) -> String {
        LocalDay.weekStart(localDate, from: run(of: localDate)?.from ?? start)
    }

    /// A calendar week's Monday, or the block's first day when the block
    /// starts later that week, so a Sunday start's first workout is week 1.
    func calendarWeekInBlock(_ monday: String) -> String {
        monday < start && LocalDay.adding(6, to: monday) >= start ? start : monday
    }
}

public enum Period: Hashable, Sendable {
    case thisWeek, lastWeek, last7Days, last28Days, thisBlock, lastBlock
    case custom(from: String, to: String)

    public enum CompareTo: String, Codable, Sendable {
        case priorPeriod = "prior_period"
        case plan
        case blockStart = "block_start"
        case none
    }

    /// The span this period means today. nil when it names a block that doesn't exist.
    public func span(today: String, block: BlockInput?, previousBlock: BlockInput?) -> Span? {
        let first = Self.weekOf(block, today)
        switch self {
        case .custom(let from, let to):
            return Span(label: "\(HouseText.day(from)) \u{2013} \(HouseText.day(to))", from: from, to: to)
        case .thisWeek:
            return Span(
                label: Self.weekLabel(first, block, "This week"), from: first, to: LocalDay.adding(6, to: first))
        case .lastWeek:
            let from = LocalDay.adding(-7, to: first)
            return Span(label: Self.weekLabel(from, block, "Last week"), from: from, to: LocalDay.adding(6, to: from))
        case .last7Days:
            return Span(label: "Last 7 days", from: LocalDay.adding(-6, to: today), to: today)
        case .last28Days:
            return Span(label: "Last 28 days", from: LocalDay.adding(-27, to: today), to: today)
        case .thisBlock:
            return block.map { Span(label: "This program", from: $0.start, to: $0.end) }
        case .lastBlock:
            return previousBlock.map { Span(label: "Last program", from: $0.start, to: $0.end) }
        }
    }

    /// The first day of a date's week: the program week's inside the block,
    /// else the calendar week's Monday.
    static func weekOf(_ block: BlockInput?, _ localDate: String) -> String {
        guard let block, block.week(of: localDate) != nil else { return LocalDay.weekStart(localDate) }
        return block.weekStart(localDate)
    }

    /// "Week 2" inside a block, else the fallback ("Last week").
    static func weekLabel(_ first: String, _ block: BlockInput?, _ fallback: String) -> String {
        block?.week(of: first).map { "Week \($0)" } ?? fallback
    }

    /// The span a period is compared with. nil for "none" and "plan"
    /// (adherence is the plan comparison).
    public static func compare(_ span: Span, to compareTo: CompareTo, block: BlockInput?) -> CompareSpan? {
        switch compareTo {
        case .none, .plan:
            return nil
        case .blockStart:
            guard let block else { return nil }
            let from = block.start
            return CompareSpan(label: "Week 1", from: from, to: LocalDay.adding(6, to: from), vs: .blockStart)
        case .priorPeriod:
            let length = LocalDay.daysBetween(span.from, span.to) + 1
            let from = LocalDay.adding(-length, to: span.from)
            let to = LocalDay.adding(-1, to: span.from)
            // A whole week: a program week inside the block, else a calendar week.
            let isWeek = weekOf(block, span.from) == span.from && length == 7
            if isWeek {
                return CompareSpan(label: weekLabel(from, block, "Prior week"), from: from, to: to, vs: .priorWeek)
            }
            let label =
                length == 7 || length == 28
                ? "Prior \(length) days" : "\(HouseText.day(from)) \u{2013} \(HouseText.day(to))"
            return CompareSpan(label: label, from: from, to: to, vs: .priorPeriod)
        }
    }
}

extension Period: Decodable {
    /// A name such as "this_week", or { from, to }.
    public init(from decoder: any Decoder) throws {
        if let name = try? decoder.singleValueContainer().decode(String.self) {
            let names: [String: Period] = [
                "this_week": .thisWeek, "last_week": .lastWeek, "last_7_days": .last7Days,
                "last_28_days": .last28Days, "this_block": .thisBlock, "last_block": .lastBlock,
            ]
            guard let period = names[name] else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: name))
            }
            self = period
            return
        }
        let range = try Span.Range(from: decoder)
        self = .custom(from: range.from, to: range.to)
    }
}

extension Span {
    /// A bare { from, to }.
    struct Range: Decodable {
        var from: String
        var to: String
    }
}
