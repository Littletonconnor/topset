// Turns the MCP Period names into local date spans, so models never do date
// math. Weeks are calendar weeks, Monday to Sunday. A block is a program run.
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

/// A program run: its first Monday, its length in weeks and its deload weeks.
public struct BlockInput: Codable, Hashable, Sendable {
    public var start: String
    public var weeks: Int
    public var deloadWeeks: [Int]

    public var end: String { LocalDay.adding(7 * weeks - 1, to: LocalDay.weekStart(start)) }

    /// Week 1, 2 … of the block a date falls in, or nil outside it.
    public func week(of localDate: String) -> Int? {
        let days = LocalDay.daysBetween(LocalDay.weekStart(start), localDate)
        let week = Int((Double(days) / 7).rounded(.down)) + 1
        return days < 0 || week > weeks ? nil : week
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
        let monday = LocalDay.weekStart(today)
        switch self {
        case .custom(let from, let to):
            return Span(label: "\(HouseText.day(from)) \u{2013} \(HouseText.day(to))", from: from, to: to)
        case .thisWeek:
            return Span(
                label: Self.weekLabel(monday, block, "This week"), from: monday, to: LocalDay.adding(6, to: monday))
        case .lastWeek:
            let from = LocalDay.adding(-7, to: monday)
            return Span(label: Self.weekLabel(from, block, "Last week"), from: from, to: LocalDay.adding(6, to: from))
        case .last7Days:
            return Span(label: "Last 7 days", from: LocalDay.adding(-6, to: today), to: today)
        case .last28Days:
            return Span(label: "Last 28 days", from: LocalDay.adding(-27, to: today), to: today)
        case .thisBlock:
            return block.map { Span(label: "This block", from: LocalDay.weekStart($0.start), to: $0.end) }
        case .lastBlock:
            return previousBlock.map { Span(label: "Last block", from: LocalDay.weekStart($0.start), to: $0.end) }
        }
    }

    /// "Week 2" inside a block, else the fallback ("Last week").
    static func weekLabel(_ monday: String, _ block: BlockInput?, _ fallback: String) -> String {
        block?.week(of: monday).map { "Week \($0)" } ?? fallback
    }

    /// The span a period is compared with. nil for "none" and "plan"
    /// (adherence is the plan comparison).
    public static func compare(_ span: Span, to compareTo: CompareTo, block: BlockInput?) -> CompareSpan? {
        switch compareTo {
        case .none, .plan:
            return nil
        case .blockStart:
            guard let block else { return nil }
            let from = LocalDay.weekStart(block.start)
            return CompareSpan(label: "Week 1", from: from, to: LocalDay.adding(6, to: from), vs: .blockStart)
        case .priorPeriod:
            let length = LocalDay.daysBetween(span.from, span.to) + 1
            let from = LocalDay.adding(-length, to: span.from)
            let to = LocalDay.adding(-1, to: span.from)
            let isCalendarWeek = LocalDay.weekStart(span.from) == span.from && length == 7
            if isCalendarWeek {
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
