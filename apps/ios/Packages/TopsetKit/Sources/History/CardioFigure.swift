import Contracts
import Foundation
import Store
import Training

/// One row of a cardio page's figures: "Mile time", how it moved, and "9:16".
nonisolated struct CardioFigure: Hashable, Sendable, Identifiable {
    let title: String
    let value: String
    /// "0:24 faster", for a gain.
    var gained: String?
    /// "since October" after a gain, "Your average", "Sun, Dec 20", or nothing.
    var detail: String?

    var id: String { title }

    /// Days the averages are over, back from today.
    static let recentDays = 28
    /// Closer than 1% is the same.
    static let level = 0.01

    /// What matters most of one kind: how fast, how far the longest went, and the heart rate.
    /// - Parameter runs: every one, newest first.
    static func all(_ runs: [RunSummary], measure: CardioMeasure, unit: RunUnit, now: Date) -> [CardioFigure] {
        let calendar = Calendar.current
        guard let latest = runs.first else { return [] }
        let start = calendar.date(byAdding: .day, value: -recentDays, to: now) ?? now
        let lately = runs.filter { $0.startedAt > start }
        let recent = lately.isEmpty ? runs : lately
        var figures: [CardioFigure] = []
        let rate = CardioRate.of(latest.exerciseID)
        if let average = rate.average(recent, unit: unit) {
            var figure = CardioFigure(
                title: rate.title(unit), value: rate.text(average, unit: unit),
                detail: String(localized: "Your average"))
            if !lately.isEmpty, let then = before(runs, until: start, now: now, calendar: calendar),
                let old = rate.average(then.runs, unit: unit), old > 0
            {
                let gain = rate.lessIsBetter ? old - average : average - old
                let size = rate.text(abs(gain), unit: unit)
                if abs(gain) / old < level {
                    figure.detail = String(localized: "Same \(then.since)")
                } else if gain > 0 {
                    figure.gained = rate.lessIsBetter ? String(localized: "\(size) faster") : size
                    figure.detail = then.since
                } else {
                    figure.detail = String(localized: "\(size) slower \(then.since)")
                }
            }
            figures.append(figure)
        }
        // The only one is its own longest.
        if runs.count > 1, let longest = runs.reversed().max(by: { measure.amount($0) < measure.amount($1) }),
            measure.amount(longest) > 0
        {
            figures.append(
                CardioFigure(
                    title: String(localized: "Longest"), value: measure.text(measure.amount(longest)),
                    detail: RunningWords(unit: unit).date(longest.startedAt, now: now)))
        }
        let beats = recent.compactMap(\.avgBpm)
        if !beats.isEmpty {
            let average = Int((Double(beats.reduce(0, +)) / Double(beats.count)).rounded())
            figures.append(
                CardioFigure(
                    title: String(localized: "Heart rate"), value: String(localized: "\(average) bpm"),
                    detail: String(localized: "Your average")))
        }
        return figures
    }

    /// The month two back, or one back for someone newer, without the days the average is over.
    private static func before(
        _ runs: [RunSummary], until start: Date, now: Date, calendar: Calendar
    ) -> (runs: [RunSummary], since: String)? {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return nil }
        for back in [2, 1] {
            guard let month = calendar.date(byAdding: .month, value: -back, to: thisMonth),
                let end = calendar.date(byAdding: .month, value: 1, to: month)
            else { continue }
            let then = runs.filter { $0.startedAt >= month && $0.startedAt < min(end, start) && $0.metres > 0 }
            guard !then.isEmpty else { continue }
            return (then, String(localized: "since \(month.formatted(.dateTime.month(.wide)))"))
        }
        return nil
    }

    /// One run's, ride's or class's own: how fast, its heart rate, steps and climb, each only when it was measured.
    static func of(_ run: RunSummary, unit: RunUnit) -> [CardioFigure] {
        var figures: [CardioFigure] = []
        let rate = CardioRate.of(run.exerciseID)
        if let value = rate.value(run, unit: unit) {
            figures.append(
                CardioFigure(
                    title: rate.title(unit), value: rate.text(value, unit: unit),
                    detail: String(localized: "Your average")))
        }
        let most = run.maxBpm.map { String(localized: "Up to \($0)") }
        if let beats = run.avgBpm ?? run.maxBpm {
            figures.append(
                CardioFigure(
                    title: run.avgBpm == nil ? String(localized: "Top heart rate") : String(localized: "Heart rate"),
                    value: String(localized: "\(beats) bpm"), detail: run.avgBpm == nil ? nil : most))
        }
        if let steps = run.detail?.steps, steps > 0 {
            figures.append(CardioFigure(title: String(localized: "Steps"), value: steps.formatted()))
        }
        if let metres = run.detail?.elevationGainM {
            let climb = RunFigure.climb(metres, unit: unit)
            figures.append(CardioFigure(title: String(localized: "Climb"), value: "\(climb.value) \(climb.unit)"))
        }
        if let source = run.source {
            figures.append(CardioFigure(title: String(localized: "Recorded by"), value: source))
        }
        return figures
    }
}
