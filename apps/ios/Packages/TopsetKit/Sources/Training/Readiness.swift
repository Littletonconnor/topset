// readiness-v1: today's HRV, resting heart rate and sleep against the
// lifter's own 30-day baseline. Ported from packages/training/src/readiness.ts.

/// One health sample.
public struct MetricInput: Codable, Hashable, Sendable {
    public var type: String
    public var value: Double
    /// The day it belongs to. Sleep counts toward the day you wake up.
    public var localDate: String

    public init(type: String, value: Double, localDate: String) {
        self.type = type
        self.value = value
        self.localDate = localDate
    }
}

public struct ReadinessResult: Codable, Hashable, Sendable {
    public enum Band: String, Codable, Sendable {
        case green, yellow, red, none
    }

    public enum Effect: String, Codable, Sendable {
        case up, neutral, down
    }

    public struct Input: Codable, Hashable, Sendable {
        public var metric: String
        public var value: Double
        public var baseline: Double
        public var deltaPct: Double
        public var effect: Effect
    }

    public var localDate: String
    public var band: Band
    public var score: Double?
    public var inputs: [Input]
    public var baselineDays: Int
    public var algorithm: String
}

public enum Readiness {
    public static let algorithm = "readiness-v1"
    public static let baselineWindowDays = 30
    public static let minBaselineDays = 14
    public static let greenMin = 70.0
    public static let yellowMin = 50.0

    /// Higher HRV and more sleep are good; a higher resting heart rate is bad.
    /// HRV weighs most because it reacts to training stress the most.
    static let inputs: [(metric: String, direction: Double, weight: Double)] = [
        ("hrv_ms", 1, 0.5),
        ("resting_hr_bpm", -1, 0.25),
        ("sleep_min", 1, 0.25),
    ]

    /// A normal day scores 75; each standard deviation of weighted change moves it 12.5.
    static let neutralScore = 75.0
    static let pointsPerSD = 12.5
    static let maxSD = 3.0
    /// A very steady baseline can't make a tiny change look huge.
    static let minSpreadPct = 0.05
    static let effectSD = 0.5

    /// Readiness for one day. An input counts only with a value today and at
    /// least 14 days of baseline. No usable input: band "none".
    public static func score(_ metrics: [MetricInput], on localDate: String) -> ReadinessResult {
        let from = LocalDay.adding(-baselineWindowDays, to: localDate)
        let byMetric = DailyValues(metrics, from: from, to: localDate)
        var baselineDates = Set<String>()
        var results: [ReadinessResult.Input] = []
        var weighted = 0.0
        var weights = 0.0
        for spec in inputs {
            guard let days = byMetric.days[spec.metric] else { continue }
            let baselineDays = days.order.filter { $0 != localDate }
            baselineDates.formUnion(baselineDays)
            guard let scored = scoreInput(spec, days: days, baselineDays: baselineDays, on: localDate) else {
                continue
            }
            weighted += scored.z * spec.weight
            weights += spec.weight
            results.append(scored.result)
        }
        let baselineDays = min(baselineDates.count, baselineWindowDays)
        guard weights > 0, baselineDays >= minBaselineDays else {
            return ReadinessResult(
                localDate: localDate, band: .none, score: nil, inputs: results,
                baselineDays: baselineDays, algorithm: algorithm)
        }
        let score = roundHalfUp(max(0, min(100, neutralScore + pointsPerSD * (weighted / weights))))
        let band: ReadinessResult.Band = score >= greenMin ? .green : score >= yellowMin ? .yellow : .red
        return ReadinessResult(
            localDate: localDate, band: band, score: score, inputs: results,
            baselineDays: baselineDays, algorithm: algorithm)
    }

    private static func scoreInput(
        _ spec: (metric: String, direction: Double, weight: Double),
        days: DailyValues.Days,
        baselineDays: [String],
        on localDate: String
    ) -> (z: Double, result: ReadinessResult.Input)? {
        let history = baselineDays.map { mean(days.values[$0] ?? []) }
        guard let today = days.values[localDate], history.count >= minBaselineDays else { return nil }
        let value = mean(today)
        let baseline = mean(history)
        let zScore = max(-maxSD, min(maxSD, (value - baseline) / spread(history, baseline) * spec.direction))
        let effect: ReadinessResult.Effect = zScore >= effectSD ? .up : zScore <= -effectSD ? .down : .neutral
        let deltaPct = baseline == 0 ? 0 : roundHalfUp((value - baseline) / baseline * 100)
        let result = ReadinessResult.Input(
            metric: spec.metric,
            value: roundHalfUp(value * 10) / 10,
            baseline: roundHalfUp(baseline),
            deltaPct: deltaPct,
            effect: effect
        )
        return (zScore, result)
    }

    static func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }

    static func spread(_ values: [Double], _ average: Double) -> Double {
        let variance =
            values.count < 2
            ? 0 : values.reduce(0) { $0 + ($1 - average) * ($1 - average) } / Double(values.count - 1)
        return max(variance.squareRoot(), abs(average) * minSpreadPct)
    }
}

/// Per metric, per day: the day's samples, in first-seen day order.
struct DailyValues {
    struct Days {
        var order: [String] = []
        var values: [String: [Double]] = [:]
    }

    var days: [String: Days] = [:]

    init(_ metrics: [MetricInput], from: String, to: String) {
        for metric in metrics where metric.localDate >= from && metric.localDate <= to && metric.value.isFinite {
            var entry = days[metric.type] ?? Days()
            if entry.values[metric.localDate] == nil { entry.order.append(metric.localDate) }
            entry.values[metric.localDate, default: []].append(metric.value)
            days[metric.type] = entry
        }
    }
}
