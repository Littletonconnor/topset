import Foundation
import Store
import Training

/// One chart on a cardio page: its number for the span, how that moved, and a bar for each day, week, month or year.
nonisolated struct CardioChart: Hashable, Sendable, Identifiable {
    nonisolated struct Bar: Hashable, Sendable, Identifiable {
        /// Its first day.
        let id: String
        /// 0 to 1, the best at the top; 0 has nothing in it.
        let share: Double
        /// "8,910", over it while it is marked or touched.
        let number: String
        /// "Wed, Dec 23".
        let name: String
        /// Under it, "Wed" or "D".
        let label: String?

        var isEmpty: Bool { share <= 0 }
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

    var id: String { title }

    /// One bar alone has nothing to stand against.
    var isDrawn: Bool { bars.count { !$0.isEmpty } > 1 }

    /// The share of the chart's height a bar's number stands on: its own bar's, or that of the tallest
    /// bar the number would cover. The chart keeps the number inside its edges.
    /// - Parameter width: the number's, as a share of the chart's.
    func top(over bar: Bar, width: Double) -> Double {
        guard let index = bars.firstIndex(of: bar) else { return bar.share }
        let place = 1 / Double(bars.count)
        let start = max(0, min((Double(index) + 0.5) * place - width / 2, 1 - width))
        // A bar fills seven tenths of its place.
        let covered = bars.enumerated().filter { other, _ in
            (Double(other) + 0.85) * place > start && (Double(other) + 0.15) * place < start + width
        }
        return max(bar.share, covered.map(\.element.share).max() ?? 0)
    }

    /// Closer than 1% is the same.
    static let level = 0.01
}

nonisolated extension CardioChart {
    /// How a chart's values read, and which way is better.
    private struct Scale {
        let lessIsBetter: Bool
        /// The value at the top and the one a bar would have no height at.
        let best: Double
        let base: Double

        /// From nothing up to the most.
        init(upTo most: Double) {
            (lessIsBetter, best, base) = (false, most, 0)
        }

        /// Between the slowest and the fastest: from zero, every mile time looks the same.
        init(speeds: [Double], lessIsBetter: Bool) {
            let (low, high) = (speeds.min() ?? 0, speeds.max() ?? 0)
            let room = max((high - low) * 1.35, (lessIsBetter ? low : high) * 0.1)
            self.lessIsBetter = lessIsBetter
            best = lessIsBetter ? low : high
            base = lessIsBetter ? low + room : high - room
        }

        /// Nothing for a gap; the least there was still stands.
        func share(of value: Double?) -> Double {
            guard let value, best != base else { return 0 }
            return min(1, max(0.04, (value - base) / (best - base)))
        }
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
        let scale = Scale(upTo: most)
        return CardioChart(
            title: String(localized: "Steps"), number: text(now), unit: String(localized: "a day"),
            change: words.change(from: old, to: now, over: buckets.span),
            bars: zip(buckets.all, values).map { Bar($0, scale.share(of: $1), text($1 ?? 0)) })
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
        let scale = Scale(speeds: timed, lessIsBetter: rate.lessIsBetter)
        return CardioChart(
            title: title ?? rate.title(unit), number: text(now), unit: nil,
            change: words.change(from: old, to: now, over: buckets.span),
            bars: zip(buckets.all, values).map { Bar($0, scale.share(of: $1), text($1 ?? 0)) })
    }

    /// How far or how long, all of the span together. What adds up is set against as much of the span
    /// before as this one has had, so a week just begun isn't a bad one.
    static func amount(
        _ runs: [RunSummary], measure: CardioMeasure, in buckets: CardioBuckets, now: Date
    ) -> CardioChart? {
        let values = byBucket(runs, buckets).map { $0.map(measure.amount).reduce(0, +) }
        let total = values.reduce(0, +)
        guard let most = values.max(), most > 0 else { return nil }
        let old = buckets.beforeSoFar.map { days in
            runs.filter { days.contains($0.localDate) }.map(measure.amount).reduce(0, +)
        }
        let words = Words(text: measure.text) { String(localized: "\(measure.text($0)) more") }
        var change = words.change(from: old, to: total, over: buckets.span)
        if let old, change.detail != nil, buckets.span == .week, buckets.beforeSoFar != buckets.before {
            // As much of last week as this one has had, until its Sunday, when that is all of it.
            let day = now.formatted(.dateTime.weekday(.wide))
            change.detail =
                change.gained == nil
                ? String(localized: "\(measure.text(old)) by \(day) last week")
                : String(localized: "than by \(day) last week")
        }
        if buckets.span == .all, let oldest = runs.last {
            change.detail = String(
                localized: "Since \(oldest.startedAt.formatted(.dateTime.month(.abbreviated).year()))")
        }
        let scale = Scale(upTo: most)
        return CardioChart(
            title: measure == .time ? String(localized: "Time") : String(localized: "Distance"),
            number: measure.text(total), unit: nil, change: change,
            bars: zip(buckets.all, values).map { Bar($0, scale.share(of: $1 > 0 ? $1 : nil), measure.text($1)) })
    }

    private init(
        title: String, number: String, unit: String?, change: (gained: String?, detail: String?), bars: [Bar]
    ) {
        self.title = title
        self.number = number
        self.unit = unit
        gained = change.gained
        detail = change.detail
        self.bars = bars
        marked = bars.last { !$0.isEmpty }?.id
    }

    private static func byBucket(_ runs: [RunSummary], _ buckets: CardioBuckets) -> [[RunSummary]] {
        buckets.all.map { bucket in runs.filter { bucket.holds($0.localDate) } }
    }
}

nonisolated extension CardioChart.Bar {
    fileprivate init(_ bucket: CardioBuckets.Bucket, _ share: Double, _ number: String) {
        self.init(id: bucket.id, share: share, number: number, name: bucket.name, label: bucket.label)
    }
}
