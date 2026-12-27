import Foundation
import Store
import Training

/// One card's chart on a cardio page: its average over the span, how that
/// moved, and a bar for each day, week, month or year.
nonisolated struct CardioChart: Hashable, Sendable, Identifiable {
    nonisolated struct Bar: Hashable, Sendable, Identifiable {
        /// Its first day.
        let id: String
        /// 0 to 1, the best at the top; 0 has nothing in it.
        let share: Double
        /// "8,910" and "steps", which take the big number's place while it is touched.
        let number: String
        let unit: String?
        /// "Wed, Dec 23".
        let name: String
        /// Under it, "Wed" or "D".
        let label: String?

        var isEmpty: Bool { share <= 0 }
    }

    /// A line across the chart, with its value beside it.
    nonisolated struct Line: Hashable, Sendable {
        let share: Double
        let text: String
    }

    /// "Steps" or "Run mile time".
    let title: String
    let number: String
    /// "a day"; nil where the title says it.
    let unit: String?
    /// "1:28 faster", for a gain.
    let gained: String?
    /// "than last week" after a gain, or "8,120 last week".
    let detail: String?
    let bars: [Bar]
    /// The latest bar with something in it.
    let marked: Bar.ID?
    let lines: [Line]

    var id: String { title }

    /// Closer than 1% is the same.
    static let level = 0.01
}

nonisolated extension CardioChart {
    /// How a chart's values read, and which way is better.
    private struct Scale {
        let lessIsBetter: Bool
        /// The value at the top line and the one a bar would have no height at.
        let best: Double
        let base: Double
        let axis: (Double) -> String

        /// From nothing up to the most.
        init(upTo most: Double, axis: @escaping (Double) -> String) {
            (lessIsBetter, best, base, self.axis) = (false, most, 0, axis)
        }

        /// Between the slowest and the fastest: from zero, every mile time looks the same.
        init(speeds: [Double], lessIsBetter: Bool, axis: @escaping (Double) -> String) {
            let (low, high) = (speeds.min() ?? 0, speeds.max() ?? 0)
            let room = max((high - low) * 1.35, (lessIsBetter ? low : high) * 0.1)
            self.lessIsBetter = lessIsBetter
            best = lessIsBetter ? low : high
            base = lessIsBetter ? low + room : high - room
            self.axis = axis
        }

        /// Nothing for a gap; the least there was still stands.
        func share(of value: Double?) -> Double {
            guard let value, best != base else { return 0 }
            return min(1, max(0.04, (value - base) / (best - base)))
        }

        var lines: [Line] { [(1, best), (0.5, (best + base) / 2)].map { Line(share: $0.0, text: axis($0.1)) } }
    }

    /// How a number reads, how a gain of one does, and which way a gain is.
    private struct Words {
        var lessIsBetter = false
        let text: (Double) -> String
        let gain: (Double) -> String

        /// A gain is said as one; anything else only gives the number before it.
        func change(from old: Double?, to now: Double, over span: CardioSpan) -> (gained: String?, detail: String?) {
            guard let old, old > 0 else { return (nil, nil) }
            let better = lessIsBetter ? old - now : now - old
            guard better / old >= CardioChart.level else { return (nil, span.before(text(old))) }
            return (gain(better), span.than)
        }
    }

    /// Steps a day.
    /// - Parameter steps: by local day.
    static func steps(_ steps: [String: Int], in buckets: CardioBuckets) -> CardioChart? {
        // Today isn't over, so it would pull the average down until midnight.
        func average(_ days: [String: Int]) -> Double? {
            let whole = days.filter { $0.key != buckets.today }
            let counted = whole.isEmpty ? days : whole
            return counted.isEmpty ? nil : Double(counted.values.reduce(0, +)) / Double(counted.count)
        }
        let values = buckets.all.map { bucket in average(steps.filter { bucket.holds($0.key) }) }
        let start = buckets.all.first?.id ?? buckets.today
        guard let now = average(steps.filter { $0.key >= start }), let most = values.compactMap({ $0 }).max() else {
            return nil
        }
        let old = buckets.before.flatMap { before in average(steps.filter { before.contains($0.key) }) }
        let text = { (value: Double) in Int(value.rounded()).formatted() }
        let words = Words(text: text) { String(localized: "\(text($0)) more") }
        let aDay = CardioBuckets.Length.day.each
        let scale = Scale(upTo: most) {
            $0.formatted(.number.notation(.compactName).precision(.significantDigits(1...2)))
        }
        return CardioChart(
            title: String(localized: "Steps"), number: text(now), unit: aDay,
            change: words.change(from: old, to: now, over: buckets.span),
            bars: zip(buckets.all, values).map { bucket, value in
                Bar(bucket, scale.share(of: value), text(value ?? 0), unit: buckets.length == .day ? nil : aDay)
            }, lines: scale.lines)
    }

    /// How fast, over everything with both a distance and a time.
    /// - Parameters:
    ///   - runs: all of one rate, newest first.
    ///   - title: "Run mile time" where other kinds stand beside it.
    static func rate(
        _ runs: [RunSummary], title: String? = nil, in buckets: CardioBuckets, unit: RunUnit
    ) -> CardioChart? {
        guard let latest = runs.first else { return nil }
        let rate = CardioRate.of(latest.exerciseID)
        let values = byBucket(runs, buckets).map { rate.average($0, unit: unit) }
        let start = buckets.all.first?.id ?? ""
        let timed = values.compactMap { $0 }
        guard !timed.isEmpty, let now = rate.average(runs.filter { $0.localDate >= start }, unit: unit) else {
            return nil
        }
        let old = buckets.before.flatMap { before in
            rate.average(runs.filter { before.contains($0.localDate) }, unit: unit)
        }
        let text = { (value: Double) in rate.text(value, unit: unit) }
        let words = Words(lessIsBetter: rate.lessIsBetter, text: text) { String(localized: "\(text($0)) faster") }
        let scale = Scale(speeds: timed, lessIsBetter: rate.lessIsBetter) {
            rate == .speed ? RunFigure.speedText($0) : timeText($0)
        }
        return CardioChart(
            title: title ?? rate.title(unit), number: text(now), unit: nil,
            change: words.change(from: old, to: now, over: buckets.span),
            bars: zip(buckets.all, values).map { Bar($0, scale.share(of: $1), text($1 ?? 0)) }, lines: scale.lines)
    }

    /// How far or how long. The page's big number says how it moved, so this doesn't.
    static func amount(_ runs: [RunSummary], measure: CardioMeasure, in buckets: CardioBuckets) -> CardioChart? {
        let values = byBucket(runs, buckets).map { $0.map(measure.amount).reduce(0, +) }
        guard let most = values.max(), most > 0 else { return nil }
        // Only the days so far count, and none before the lifter's first.
        let first = runs.last?.localDate ?? buckets.today
        let count = buckets.all.count { $0.id <= buckets.today && $0.end > first }
        let scale = Scale(upTo: most, axis: measure.axis)
        return CardioChart(
            title: measure == .time ? String(localized: "Time") : String(localized: "Distance"),
            number: measure.text(values.reduce(0, +) / Double(max(count, 1))), unit: buckets.length.each,
            change: (nil, nil),
            bars: zip(buckets.all, values).map { Bar($0, scale.share(of: $1 > 0 ? $1 : nil), measure.text($1)) },
            lines: scale.lines)
    }

    private init(
        title: String, number: String, unit: String?, change: (gained: String?, detail: String?), bars: [Bar],
        lines: [Line]
    ) {
        self.title = title
        self.number = number
        self.unit = unit
        gained = change.gained
        detail = change.detail
        self.bars = bars
        marked = bars.last { !$0.isEmpty }?.id
        self.lines = lines
    }

    private static func byBucket(_ runs: [RunSummary], _ buckets: CardioBuckets) -> [[RunSummary]] {
        buckets.all.map { bucket in runs.filter { bucket.holds($0.localDate) } }
    }
}

nonisolated extension CardioChart.Bar {
    fileprivate init(_ bucket: CardioBuckets.Bucket, _ share: Double, _ number: String, unit: String? = nil) {
        self.init(id: bucket.id, share: share, number: number, unit: unit, name: bucket.name, label: bucket.label)
    }
}
