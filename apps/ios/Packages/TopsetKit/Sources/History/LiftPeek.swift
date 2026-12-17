import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A lift's history mid-workout, in the sheet the live workout opens: today's
/// sets so far against last time, set by set, the next one on a grey fill;
/// then where today's heaviest set sits on the strength curve, next to the
/// best for its reps; then the est. max line. The curve and the line are the
/// lift page's own, so the two never read differently. A first time says the
/// sets logged today start the history.
public struct LiftPeek: View {
    let exerciseID: String
    /// When the workout started: sessions before it count as history.
    let before: Date
    /// The sets logged so far today, in order.
    let today: [SetInput]

    @Environment(\.modelContext) private var context
    @State private var history: ExerciseHistory?
    @State private var log: LiftLog?
    @State private var curve: StrengthCurve?
    @State private var figures = ExerciseHistory.Figures.empty
    @State private var selected: TrendChart.Point?

    public init(exerciseID: String, before: Date, today: [SetInput]) {
        self.exerciseID = exerciseID
        self.before = before
        self.today = today
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if let history {
                if history.sessions.isEmpty {
                    ContentUnavailableView(
                        "First time", systemImage: "clock.arrow.circlepath",
                        description: Text("The sets you log today start its history."))
                } else {
                    lastSets
                    if let curve, !curve.bests.isEmpty {
                        sectionTitle(todayTop == nil ? "Weights and reps" : "Where today sits")
                        StrengthCurveCard(curve: curve, today: todayTop)
                    }
                    yourMax
                }
            }
        }
        .task(id: exerciseID) {
            let all = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            let earlier = ExerciseHistory(sessions: all.sessions.filter { $0.date < before })
            let sets = await LiftLog.make(earlier, today: today.isEmpty ? nil : today)
            let strength = await StrengthCurve.make(earlier, now: before)
            let whole = await ExerciseHistory.figures(earlier, since: .distantPast)
            guard !Task.isCancelled else { return }
            log = sets
            curve = strength
            figures = whole
            history = earlier
        }
    }

    @ViewBuilder
    private var lastSets: some View {
        if let log, let date = log.lastDate {
            LastSetsCard(
                title: today.isEmpty ? "Last time" : "Today",
                trailing: today.isEmpty
                    ? date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    : "vs last time, \(date.formatted(.dateTime.month(.abbreviated).day()))",
                rows: log.last, footer: recordLine ?? (today.isEmpty ? log.heldText : nil),
                footerIsRecord: recordLine != nil)
        }
    }

    /// Today's heaviest working set on the curve's rep counts.
    private var todayTop: StrengthCurve.Point? {
        LiftLog.work(today).compactMap { set -> StrengthCurve.Point? in
            guard let load = set.loadLb, load > 0, let reps = set.reps, StrengthCurve.reps.contains(reps) else {
                return nil
            }
            return StrengthCurve.Point(reps: reps, loadLb: load)
        }
        .max { ($0.loadLb, $0.reps) < ($1.loadLb, $1.reps) }
    }

    /// "New best: 335 × 8." when a set logged today is the heaviest ever done for its reps.
    private var recordLine: String? {
        guard let curve else { return nil }
        let records = LiftLog.work(today).filter { set in
            guard let load = set.loadLb, let reps = set.reps else { return false }
            let best = curve.bests.first { $0.reps == reps }?.loadLb
            return best.map { load > $0 } ?? false
        }
        guard let set = records.max(by: { ($0.loadLb ?? 0) < ($1.loadLb ?? 0) }), let load = set.loadLb else {
            return nil
        }
        let best = curve.bests.first { $0.reps == set.reps }.map {
            " Your best for \($0.reps) was \(loadText($0.loadLb))."
        }
        return "New best: \(loadText(load)) × \(set.reps ?? 0).\(best ?? "")"
    }

    @ViewBuilder
    private var yourMax: some View {
        let steps = figures.steps
        if steps.count >= LiftPageFigures.lineFrom, let first = steps.first, let last = steps.last {
            sectionTitle("Your max")
            ChartCard(
                period: nil,
                label: selected.map { "Est. max · \($0.date.formatted(.dateTime.month(.abbreviated).day()))" }
                    ?? String(localized: "Est. max · all time"),
                value: selected.map { decimalText($0.value.rounded()) } ?? loadText(last.trendLb, whole: true),
                unit: WeightUnit.current.symbol,
                detail: ExerciseScreen.change(last.trendLb - first.trendLb, since: first.date, of: first.trendLb)
            ) {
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

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            .padding(.top, Space.s2)
    }
}
