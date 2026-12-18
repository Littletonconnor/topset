import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Strength on the Lifts tab: one card with a chart per lift, stacked on the
/// same dates so a year reads across all of them at once. Each lift keeps its
/// own scale, so a 135 lb press climbs as plainly as a 400 lb deadlift. Bench
/// press, squat and deadlift come first; Edit picks up to five and their
/// order. Tap a lift for its page.
struct StrengthStack: View {
    /// The ranges the stack offers: a month is too short to read strength in.
    static let periods: [ExerciseScreen.Period] = [.threeMonths, .sixMonths, .year, .all]
    /// Each lift's chart height: short, so three fit on one screen.
    static let chartHeight: CGFloat = 96

    @Environment(\.modelContext) private var context
    @Query(sort: \ExerciseStats.lastPerformedAt, order: .reverse) private var stats: [ExerciseStats]
    @AppStorage(StrengthLifts.storageKey) private var saved = ""
    @State private var period = ExerciseScreen.Period.year
    @State private var figures: [String: ExerciseHistory.Figures] = [:]
    @State private var editing = false

    var body: some View {
        let lifts = shown
        if !lifts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s2) {
                Picker("Range", selection: $period) {
                    ForEach(Self.periods) { Text(verbatim: $0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, Space.s2)
                HStack(alignment: .firstTextBaseline) {
                    Text("Strength").font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.s2)
                    Button("Edit") { editing = true }
                        .font(.topsetBody).foregroundStyle(.tint)
                        .frame(minHeight: HitTarget.min)
                }
                VStack(spacing: 0) {
                    ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, stat in
                        if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                        NavigationLink(value: ExerciseScreen.Route(stat.exerciseID)) {
                            StrengthStackRow(
                                exerciseID: stat.exerciseID, name: stat.name, figures: figures[stat.exerciseID],
                                period: period, dates: dates, showsDates: index == lifts.count - 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
            .task(id: Load(ids: lifts.map(\.exerciseID), period: period, latest: stats.first?.lastPerformedAt)) {
                await load(lifts.map(\.exerciseID))
            }
            .sheet(isPresented: $editing) {
                StrengthChartsSheet(
                    available: available.map { ($0.exerciseID, $0.name) }, chosen: lifts.map(\.exerciseID)
                ) { saved = StrengthLifts.encode($0) }
            }
        }
    }

    /// Lifts with an est. max, the most recent first.
    private var available: [ExerciseStats] {
        stats.filter { $0.bestE1RMLb != nil }
    }

    private var shown: [ExerciseStats] {
        let byID = Dictionary(available.map { ($0.exerciseID, $0) }) { first, _ in first }
        return StrengthLifts.shown(saved: saved, available: available.map(\.exerciseID)).compactMap { byID[$0] }
    }

    /// What the charts depend on, so they load again only when one changes.
    private struct Load: Equatable {
        let ids: [String]
        let period: ExerciseScreen.Period
        let latest: Date?
    }

    /// The dates every chart spans: the range back from today, or from the
    /// first session of any shown lift for All.
    private var dates: ClosedRange<Date> {
        let now = Date.now
        let start =
            period.months == nil
            ? figures.values.compactMap { $0.steps.first?.date }.min() ?? now : period.start(from: now)
        return min(start, now)...now
    }

    /// Each lift's history off the main actor, then its figures for the range.
    private func load(_ ids: [String]) async {
        let container = context.container
        let start = period.start()
        var loaded: [String: ExerciseHistory.Figures] = [:]
        for id in ids {
            let history = await ExerciseHistoryQuery.load(id, from: container)
            loaded[id] = await ExerciseHistory.figures(history, since: start)
            guard !Task.isCancelled else { return }
        }
        figures = loaded
    }
}

/// One lift in the stack: its drawing, name and est. max, how it moved over
/// the range, then its line.
private struct StrengthStackRow: View {
    let exerciseID: String
    let name: String
    let figures: ExerciseHistory.Figures?
    let period: ExerciseScreen.Period
    let dates: ClosedRange<Date>
    let showsDates: Bool

    var body: some View {
        let steps = figures?.steps ?? []
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exerciseID, size: 36)
                Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                Spacer(minLength: Space.s2)
                if let last = steps.last {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: loadText(last.trendLb, whole: true))
                            .font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: WeightUnit.current.symbol).font(.topsetFootnote).foregroundStyle(Palette.ink3)
                    }
                }
            }
            ChartDetailView(detail: Self.detail(steps, period: period))
            if steps.count >= 2 {
                TrendChart(
                    points: steps.map {
                        TrendChart.Point(id: $0.id, date: $0.date, value: WeightUnit.current.fromPounds($0.trendLb))
                    },
                    gaps: figures?.gaps ?? [], axis: { decimalText($0.rounded()) },
                    audio: .init(
                        title: name, measure: String(localized: "Estimated max"), unit: WeightUnit.current.symbol),
                    height: StrengthStack.chartHeight, dates: dates, showsDates: showsDates, selected: .constant(nil)
                )
                .padding(.top, Space.s1)
                .allowsHitTesting(false)
            }
        }
        .padding(Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    /// "↑ 35 lb since Dec 18", Level, or what draws the line.
    static func detail(_ steps: [ExerciseHistory.Step], period: ExerciseScreen.Period) -> ChartDetail {
        guard let first = steps.first, let last = steps.last, steps.count > 1 else {
            return steps.isEmpty
                ? .note(String(localized: "No sessions in \(period.words). Pick a longer range."))
                : .note(String(localized: "Its line starts with your next session."))
        }
        return ExerciseScreen.change(last.trendLb - first.trendLb, since: first.date, of: first.trendLb)
    }
}
