import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A lift's page, one scroll in the order a lifter asks: how far have I come, what's my max (a
/// range until three sessions draw a line), how regularly do I do it, and how
/// many reps I get at the weights I use most.
/// Every session is one row away, at the end.
extension ExerciseScreen {
    @ViewBuilder
    func liftPage(_ history: ExerciseHistory) -> some View {
        ThenAndNowCard(lift.thenAndNow, exercise: exercise, gym: gym)
        strength(history)
        if let weeks {
            sectionTitle("Frequency")
            FrequencyCard(weeks: weeks)
        }
        if let repsAtWeight, !repsAtWeight.weights.isEmpty {
            sectionTitle("Reps at your weights")
            RepsAtWeightCard(reps: repsAtWeight)
        }
        allSessionsRow
    }

    /// All N sessions, a row at the end of the page.
    private var allSessionsRow: some View {
        Button {
            showsSessions = true
        } label: {
            HStack {
                Text(verbatim: "All \(rows.count) \(rows.count == 1 ? "workout" : "workouts")").foregroundStyle(.tint)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .font(.topsetBody)
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .padding(.top, Space.s2)
    }

    @ViewBuilder
    private func strength(_ history: ExerciseHistory) -> some View {
        switch lift.strength {
        case .line:
            sectionTitle("Est. max")
            strengthChart(history)
        case .range(let about, let low, let high):
            sectionTitle("Est. max")
            StrengthCard(aboutLb: about, detail: LiftPageFigures.rangeText(lowLb: low, highLb: high))
        case .about(let about):
            sectionTitle("Est. max")
            StrengthCard(aboutLb: about, detail: fromText(history))
        case .climb(let kind):
            sectionTitle(kind == .reps ? "Most reps" : "Top set")
            climbChart(kind)
        case .noEstimate:
            EmptyView()
        }
    }

    /// "From your Dec 14 top set, 265 × 7 @ 8."
    private func fromText(_ history: ExerciseHistory) -> String? {
        guard let step = history.steps(since: .distantPast).last, let set = figures.bestSets[step.id]
        else { return nil }
        return "From your \(step.date.formatted(.dateTime.month(.abbreviated).day())) set, \(set)."
    }

    /// The best of each session and the two before it, so one off day
    /// never reads as lost strength. Touch and hold reads a session.
    private func strengthChart(_ history: ExerciseHistory) -> some View {
        let steps = figures.steps
        return ChartCard(
            period: $period, periods: periods, label: strengthLabel, value: strengthValue(steps),
            unit: WeightUnit.current.symbol,
            detail: strengthDetail(history, steps: steps)
        ) {
            if steps.count >= 2 {
                TrendChart(
                    points: steps.map {
                        TrendChart.Point(id: $0.id, date: $0.date, value: WeightUnit.current.fromPounds($0.trendLb))
                    },
                    gaps: figures.gaps, axis: { decimalText($0.rounded()) },
                    audio: .init(
                        title: String(localized: "Est. max"), measure: String(localized: "Weight"),
                        unit: WeightUnit.current.symbol),
                    selected: $selected)
            }
        }
    }

    private var strengthLabel: String {
        if let selected { return "Est. max · \(selected.date.formatted(.dateTime.month(.abbreviated).day()))" }
        return "Est. max · \(period.words)"
    }

    private func strengthValue(_ steps: [ExerciseHistory.Step]) -> String {
        if let selected { return decimalText(selected.value.rounded()) }
        return steps.last.map { loadText($0.trendLb, whole: true) } ?? "\u{2013}"
    }

    private func strengthDetail(_ history: ExerciseHistory, steps: [ExerciseHistory.Step]) -> ChartDetail {
        if let selected, let step = steps.first(where: { $0.id == selected.id }) {
            return .note(Self.pointNote(step, set: figures.bestSets[step.trendID]))
        }
        if let back = Self.backAfterBreak(history) { return .note(back) }
        guard let first = steps.first, let last = steps.last, steps.count > 1 else {
            return .note(String(localized: "Pick a longer range to see the line."))
        }
        if let calibration, calibration.state != .calibrated {
            let low = calibration.e1rmLb * (1 - calibration.spread)
            let high = calibration.e1rmLb * (1 + calibration.spread)
            return .note(LiftPageFigures.rangeText(lowLb: low, highLb: high))
        }
        return Self.change(
            last.trendLb - first.trendLb, since: first.date, of: first.trendLb, topSetLb: topSetChange(steps))
    }

    /// How far the heaviest set moved over the line, first session to last.
    private func topSetChange(_ steps: [ExerciseHistory.Step]) -> Double? {
        let ids = Set(steps.map(\.id))
        let work = figures.work.filter { ids.contains($0.id) }
        guard work.count > 1, let first = work.first, let last = work.last else { return nil }
        return last.topLoadLb - first.topLoadLb
    }

    /// What a touched point's number comes from: "From your best set that
    /// day, 210 × 6 @ 7." or, when an earlier session holds the line up,
    /// "From your Dec 13 set, 225 × 5 @ 8. The line keeps your best of 3
    /// sessions, so one off day won't drop it."
    static func pointNote(_ step: ExerciseHistory.Step, set: String?) -> String {
        guard step.trendID != step.id else {
            guard let set else { return String(localized: "From your best set that day.") }
            return "From your best set that day, \(set)."
        }
        let date = step.trendDate.formatted(.dateTime.month(.abbreviated).day())
        let from = set.map { "From your \(date) set, \($0)." } ?? "From your \(date) workout."
        return
            "\(from) The line keeps your best of \(ExerciseHistory.trendWindow) workouts, so one off day won't drop it."
    }

    /// "↑ 19 lb since Sep 4" in green, "3 lb lower since Sep 4" in grey, or
    /// "Flat since Sep 4". Under 4% of the weight is a normal day's swing in an
    /// estimate, so it reads Flat unless the heaviest set went up: "↑ 15 lb on your top set since Sep 4".
    static func change(
        _ pounds: Double, since date: Date, of base: Double? = nil, topSetLb: Double? = nil
    ) -> ChartDetail {
        let shown = WeightUnit.current.fromPounds(pounds).rounded()
        let swing = base.map { abs(pounds) < $0 * ExerciseHistory.levelShare } ?? false
        if shown == 0 || swing {
            guard let topSetLb, topSetLb > 0, pounds >= 0 else { return .note("Flat \(since(date))") }
            return .change("\(loadLabel(topSetLb)) on your top set", up: true, since: since(date))
        }
        let size = "\(decimalText(abs(shown))) \(WeightUnit.current.symbol)"
        return shown > 0
            ? .change(size, up: true, since: since(date)) : .change("\(size) lower", up: false, since: since(date))
    }

    /// "Your best is still 264 lb, from Nov 7." when the latest session came
    /// after three weeks or more off and sits under the best; nil otherwise.
    static func backAfterBreak(_ history: ExerciseHistory) -> String? {
        let steps = Array(history.steps(since: .distantPast).reversed())
        guard steps.count > 1, steps[0].date.timeIntervalSince(steps[1].date) >= 21 * 86_400 else { return nil }
        guard let best = steps.dropFirst().max(by: { $0.e1rmLb < $1.e1rmLb }), best.e1rmLb > steps[0].e1rmLb
        else { return nil }
        return
            "Your best is still \(loadLabel(best.e1rmLb, whole: true)), from \(best.date.formatted(.dateTime.month(.abbreviated).day()))."
    }
}
