import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A lift's page in the order a lifter asks: Next time, Last time, Records,
/// Strength and Sessions, then Sets a week as a row.
extension ExerciseScreen {
    @ViewBuilder
    func liftPage(_ history: ExerciseHistory) -> some View {
        if let nextTime {
            NextTimeCard(target: nextTime.target, because: nextTime.because)
        }
        if let last = lift.lastTime {
            let day = last.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            sectionTitle("Last time", trailing: day)
            LastTimeCard(lastTime: last)
        }
        if !lift.records.isEmpty {
            sectionTitle("Records")
            RepRecordsCard(records: lift.records)
        }
        strength(history)
        recordsAndSessions(showsRecords: false)
        setsAWeekRow
    }

    @ViewBuilder
    private func strength(_ history: ExerciseHistory) -> some View {
        switch lift.strength {
        case .line:
            sectionTitle("Strength", trailing: String(localized: "Est. max"))
            strengthChart(history)
        case .range(let about, let low, let high):
            sectionTitle("Strength", trailing: String(localized: "Est. max"))
            StrengthCard(aboutLb: about, detail: LiftPageFigures.rangeText(lowLb: low, highLb: high))
        case .about(let about):
            sectionTitle("Strength", trailing: String(localized: "Est. max"))
            StrengthCard(aboutLb: about, detail: fromText(history))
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
            period: $period, label: strengthLabel, value: strengthValue(steps), unit: WeightUnit.current.symbol,
            detail: strengthDetail(history, steps: steps)
        ) {
            if steps.count >= 2 {
                TrendChart(
                    points: steps.map {
                        TrendChart.Point(id: $0.id, date: $0.date, value: WeightUnit.current.fromPounds($0.trendLb))
                    },
                    gaps: figures.gaps, axis: { decimalText($0.rounded()) },
                    audio: .init(
                        title: String(localized: "Estimated max"), measure: String(localized: "Weight"),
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
        if let selected {
            let set = figures.bestSets[selected.id].map { " That day: \($0)." } ?? ""
            return .note("Best of your last \(ExerciseHistory.trendWindow) sessions.\(set)")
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
        return Self.change(last.trendLb - first.trendLb, since: first.date, of: first.trendLb)
    }

    /// Sets a week, a row at the end of the page.
    private var setsAWeekRow: some View {
        Button {
            showsSetsAWeek = true
        } label: {
            HStack {
                Text("Sets a week").foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text(verbatim: "\(WeekSets.setsText(weekSets.thisWeek)) this week").foregroundStyle(Palette.ink2)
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

    /// Sets a week on its own screen, pushed from the row.
    func setsAWeekScreen(_ history: ExerciseHistory) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                setsPage(history)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text("Sets a week"))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// "↑ 19 lb since Sep 4" in green, "3 lb lower since Sep 4" in grey, or
    /// "Level since Sep 4". Under 4% of the weight is a normal day's swing,
    /// so it reads Level.
    static func change(_ pounds: Double, since date: Date, of base: Double? = nil) -> ChartDetail {
        let shown = WeightUnit.current.fromPounds(pounds).rounded()
        let swing = base.map { abs(pounds) < $0 * levelShare } ?? false
        if shown == 0 || swing { return .note("Level \(since(date))") }
        let size = "\(decimalText(abs(shown))) \(WeightUnit.current.symbol)"
        return shown > 0
            ? .change(size, up: true, since: since(date)) : .change("\(size) lower", up: false, since: since(date))
    }

    /// A change in estimated strength smaller than this share is a day's swing.
    static let levelShare = 0.04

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
