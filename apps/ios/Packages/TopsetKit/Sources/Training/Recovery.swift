// Readiness across a period: one band a day, and the count of green, yellow
// and red days. Ported from packages/training/src/recovery.ts.

public struct Recovery: Codable, Hashable, Sendable {
    public struct Counts: Codable, Hashable, Sendable {
        public var green = 0
        public var yellow = 0
        public var red = 0
    }

    public struct Day: Codable, Hashable, Sendable {
        public var date: String
        public var band: ReadinessResult.Band
        public var score: Double?
        public var word: String
    }

    public var readinessDays: Counts
    /// "4 green, 3 yellow".
    public var display: String
    public var days: [Day]

    /// Each band's word. Status colours always carry one.
    public static func word(_ band: ReadinessResult.Band) -> String {
        switch band {
        case .green: "Recovered"
        case .yellow: "Take it steady"
        case .red: "Go lighter"
        case .none: "No data"
        }
    }

    /// Readiness for each day from `from` to `to`.
    public static func days(_ metrics: [MetricInput], from: String, to: String) -> [Day] {
        let earliest = LocalDay.adding(-Readiness.baselineWindowDays, to: from)
        let relevant = metrics.filter { $0.localDate >= earliest && $0.localDate <= to }
        var days: [Day] = []
        var date = from
        while date <= to {
            let result = Readiness.score(relevant, on: date)
            days.append(Day(date: date, band: result.band, score: result.score, word: word(result.band)))
            date = LocalDay.adding(1, to: date)
        }
        return days
    }

    /// Readiness for a period up to `asOf`. nil when no day has a band.
    public static func over(_ metrics: [MetricInput], from: String, to: String, asOf: String) -> Recovery? {
        let end = to < asOf ? to : asOf
        guard end >= from else { return nil }
        let days = days(metrics, from: from, to: end)
        var counts = Counts()
        for day in days {
            switch day.band {
            case .green: counts.green += 1
            case .yellow: counts.yellow += 1
            case .red: counts.red += 1
            case .none: break
            }
        }
        let parts = [("green", counts.green), ("yellow", counts.yellow), ("red", counts.red)]
            .filter { $0.1 > 0 }
            .map { "\($0.1) \($0.0)" }
        guard !parts.isEmpty else { return nil }
        return Recovery(readinessDays: counts, display: parts.joined(separator: ", "), days: days)
    }
}
