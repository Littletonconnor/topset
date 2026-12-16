import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What sits under each tab of a lift's page.
extension ExerciseScreen {
    /// Est. 1RM: the chart card, the next milestone (or Next time after one
    /// session or a break), records and sessions.
    @ViewBuilder
    func e1rmPage(_ history: ExerciseHistory) -> some View {
        let steps = figures.steps
        let back = Self.backAfterBreak(history)
        ChartCard(
            period: $period, label: e1rmLabel, value: e1rmValue(steps), unit: WeightUnit.current.symbol,
            detail: e1rmDetail(history, steps: steps, back: back)
        ) {
            if steps.count >= 3 {
                TrendChart(
                    points: steps.map {
                        TrendChart.Point(id: $0.id, date: $0.date, value: WeightUnit.current.fromPounds($0.e1rmLb))
                    },
                    gaps: figures.gaps, axis: { decimalText($0.rounded()) },
                    audio: .init(
                        title: String(localized: "Estimated max"), measure: String(localized: "Weight"),
                        unit: WeightUnit.current.symbol),
                    selected: $selected)
            } else if steps.count == 2, let first = steps.first, let last = steps.last {
                ThenNowBars(first: first, last: last, history: history)
            }
        }
        if let nextTime, steps.count < 2 || back != nil {
            NextTimeCard(target: nextTime.target, because: nextTime.because)
        }
        if steps.count >= 3, back == nil {
            ProgressHero(
                history: history, figures: figures, milestone: Self.milestone(figures, loading: loading),
                loading: loading, gym: Self.barGym(history, gym: gym, loading: loading))
        }
        recordsAndSessions()
    }

    private var e1rmLabel: String {
        if let selected { return "Est. 1RM · \(selected.date.formatted(.dateTime.month(.abbreviated).day()))" }
        if figures.steps.count == 1, let only = figures.steps.first {
            return "Est. 1RM · \(only.date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        return "Est. 1RM · \(period.words)"
    }

    private func e1rmValue(_ steps: [ExerciseHistory.Step]) -> String {
        if let selected { return decimalText(selected.value.rounded()) }
        return steps.last.map { loadText($0.e1rmLb, whole: true) } ?? "\u{2013}"
    }

    private func e1rmDetail(_ history: ExerciseHistory, steps: [ExerciseHistory.Step], back: String?)
        -> ChartDetail
    {
        if let selected {
            return figures.bestSets[selected.id].map { ChartDetail.note("Top set \($0)") } ?? .empty
        }
        if let back { return .note(back) }
        guard let first = steps.first, let last = steps.last else {
            return .note(String(localized: "No sessions in this range. Pick a longer one."))
        }
        guard steps.count > 1 else {
            return history.latest.map {
                ChartDetail.note(ProgressHero.sentence(steps: steps, latest: $0, sessions: history.sessions.count))
            } ?? .empty
        }
        return Self.change(last.e1rmLb - first.e1rmLb, since: first.date)
    }

    /// "↑ 19 lb since Sep 4" in green, "3 lb lower since Sep 4" in grey, or
    /// "Level since Sep 4".
    static func change(_ pounds: Double, since date: Date) -> ChartDetail {
        let shown = WeightUnit.current.fromPounds(pounds).rounded()
        if shown == 0 { return .note("Level \(since(date))") }
        let size = "\(decimalText(abs(shown))) \(WeightUnit.current.symbol)"
        return shown > 0
            ? .change(size, up: true, since: since(date)) : .change("\(size) lower", up: false, since: since(date))
    }

    /// "Your best is still 264 lb, from Nov 7." when the latest session came
    /// after three weeks or more off and sits under the best; nil otherwise.
    static func backAfterBreak(_ history: ExerciseHistory) -> String? {
        let dated = history.sessions.filter { $0.e1rmLb != nil }
        guard dated.count > 1, let latest = dated.first, let e1rm = latest.e1rmLb,
            latest.date.timeIntervalSince(dated[1].date) >= 21 * 86_400
        else { return nil }
        guard let best = dated.dropFirst().max(by: { ($0.e1rmLb ?? 0) < ($1.e1rmLb ?? 0) }), let bestLb = best.e1rmLb,
            bestLb > e1rm
        else { return nil }
        return
            "Your best is still \(loadLabel(bestLb, whole: true)), from \(best.date.formatted(.dateTime.month(.abbreviated).day()))."
    }

    /// Top set: the heaviest set each session, Next time, your best at each
    /// weight, and sessions by their top set.
    @ViewBuilder
    func topSetPage(_ history: ExerciseHistory) -> some View {
        let start = period.start()
        let tops = history.sessions.reversed().filter { $0.date >= start }.compactMap { session in
            DaySummary.top(session.sets).map { (session, $0) }
        }
        ChartCard(
            period: $period, label: topLabel(tops.map(\.0)),
            value: topValue(tops.map { ($0.0.id, $0.1) }) ?? "\u{2013}",
            detail: topDetail(tops.map { ($0.0.date, $0.1) })
        ) {
            if tops.count >= 2 {
                TrendChart(
                    points: tops.compactMap { session, set in
                        set.loadLb.map {
                            TrendChart.Point(
                                id: session.id, date: session.date, value: WeightUnit.current.fromPounds($0))
                        }
                    },
                    dots: true, axis: { decimalText($0) },
                    audio: .init(
                        title: String(localized: "Top set"), measure: String(localized: "Weight"),
                        unit: WeightUnit.current.symbol),
                    selected: $selected)
            }
        }
        if let nextTime {
            NextTimeCard(target: nextTime.target, because: nextTime.because)
        }
        let weights = WeightRow.rows(history.sessions)
        if !weights.isEmpty {
            sectionTitle("At each weight")
            WeightRowsCard(rows: weights)
        }
        recordsAndSessions(topOnly: true, showsRecords: false)
    }

    private func topLabel(_ sessions: [ExerciseHistory.Session]) -> String {
        if let selected { return "Top set · \(selected.date.formatted(.dateTime.month(.abbreviated).day()))" }
        return "Top set · \(period.words)"
    }

    private func topValue(_ tops: [(String, SetInput)]) -> String? {
        let set = selected.flatMap { picked in tops.first { $0.0 == picked.id }?.1 } ?? tops.last?.1
        return set.map(LiftRecords.text)
    }

    private func topDetail(_ tops: [(Date, SetInput)]) -> ChartDetail {
        if let selected, let set = tops.first(where: { $0.0 == selected.date })?.1, let rpe = set.rpe {
            return .note("RPE \(decimalText(rpe))")
        }
        guard tops.count > 1, let first = tops.first, let last = tops.last, let from = first.1.loadLb,
            let to = last.1.loadLb
        else { return tops.last?.1.rpe.map { ChartDetail.note("RPE \(decimalText($0))") } ?? .empty }
        return Self.change(to - from, since: first.0)
    }
}
