// Body trend: a body weight or measurement over time, as the 7-day average,
// its change over 4 weeks, and calendar-week averages. Averages are rounded to
// a tenth and the change is the difference of the rounded averages, so the
// numbers a lifter reads always add up.
// Ported from packages/training/src/bodyTrend.ts.

/// One day's value, in the unit the type's name ends with (lb, in, pct).
public struct BodyEntry: Codable, Hashable, Sendable {
    public var localDate: String
    public var value: Double

    public init(localDate: String, value: Double) {
        self.localDate = localDate
        self.value = value
    }
}

public struct BodyWeek: Codable, Hashable, Sendable {
    /// Monday.
    public var weekOf: String
    public var average: Double
    public var entries: Int
}

public struct BodyTrend: Codable, Hashable, Sendable {
    public var latest: BodyEntry
    /// The average of entries in the 7 days ending on the latest entry.
    public var average7d: Double
    /// `average7d` against the 7 days ending 28 days before the latest entry;
    /// nil with no entry there.
    public var change4w: Double?
    /// Newest first, only weeks with an entry.
    public var weeks: [BodyWeek]

    /// The days the average spans, the latest one included.
    public static let averageDays = 7
    /// How far back the change looks.
    public static let changeDays = 28

    enum CodingKeys: String, CodingKey {
        case latest
        case average7d = "average_7d"
        case change4w = "change_4w"
        case weeks
    }

    /// The trend of one body measure, from at most one entry a day. Nil with
    /// no entries. Entries may come in any order.
    public static func of(_ entries: [BodyEntry]) -> BodyTrend? {
        let sorted = entries.sorted { $0.localDate < $1.localDate }
        guard let latest = sorted.last else { return nil }
        let now = averageTenths(window(sorted, endingOn: latest.localDate))
        let before = window(sorted, endingOn: LocalDay.adding(-changeDays, to: latest.localDate))
        return BodyTrend(
            latest: latest, average7d: Double(now) / 10,
            change4w: before.isEmpty ? nil : Double(now - averageTenths(before)) / 10,
            weeks: weeks(of: sorted))
    }

    /// The 7-day average alone, of entries already sorted oldest first: what
    /// `of(_:)` gives as `average7d`, without the weeks, for callers that
    /// need it at many points in time. Nil with no entries.
    public static func average7d(sorted entries: ArraySlice<BodyEntry>) -> Double? {
        guard let latest = entries.last else { return nil }
        return Double(averageTenths(window(entries, endingOn: latest.localDate))) / 10
    }

    private static func window<Entries: Collection<BodyEntry>>(_ entries: Entries, endingOn last: String) -> [Double] {
        let first = LocalDay.adding(-(averageDays - 1), to: last)
        return entries.filter { $0.localDate >= first && $0.localDate <= last }.map(\.value)
    }

    /// Tenths, half up: values here are positive.
    private static func averageTenths(_ values: [Double]) -> Int {
        Int((values.reduce(0, +) / Double(values.count) * 10).rounded(.toNearestOrAwayFromZero))
    }

    private static func weeks(of entries: [BodyEntry]) -> [BodyWeek] {
        let byWeek = Dictionary(grouping: entries) { LocalDay.weekStart($0.localDate) }
        return byWeek.keys.sorted(by: >).map { week in
            let values = (byWeek[week] ?? []).map(\.value)
            return BodyWeek(weekOf: week, average: Double(averageTenths(values)) / 10, entries: values.count)
        }
    }
}
