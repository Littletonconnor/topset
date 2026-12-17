import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A lift's history mid-workout, in the sheet the live workout opens. It
/// opens on Recent: today's sets so far against last time, set by set, the
/// next one on a grey fill, and every session on one scale with today joining
/// the line. Progress and Records are the lift page's own, so the two never
/// read differently. A first time says the sets logged today start the history.
public struct LiftPeek: View {
    let exerciseID: String
    /// When the workout started: sessions before it count as history.
    let before: Date
    /// The sets logged so far today, in order.
    let today: [SetInput]

    @Environment(\.modelContext) private var context
    @State private var tab = ExerciseScreen.LiftTab.recent
    @State private var history: ExerciseHistory?
    @State private var log: LiftLog?
    @State private var bests: LiftBests?
    @State private var figures = ExerciseHistory.Figures.empty
    @State private var selected: TrendChart.Point?
    @State private var compared: [ComparedWithCard.Row] = []

    /// Sessions listed under Today in the sheet.
    static let shown = 7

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
                    Picker("Show", selection: $tab) {
                        Text("Recent").tag(ExerciseScreen.LiftTab.recent)
                        Text("Progress").tag(ExerciseScreen.LiftTab.progress)
                        Text("Records").tag(ExerciseScreen.LiftTab.records)
                    }
                    .pickerStyle(.segmented)
                    switch tab {
                    case .recent: recent
                    case .progress: progress
                    case .records: records
                    }
                }
            }
        }
        .task(id: exerciseID) {
            let all = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            let earlier = ExerciseHistory(sessions: all.sessions.filter { $0.date < before })
            let traits = Catalog.exercise(exerciseID)?.traits
            let recent = await LiftLog.make(earlier, traits: traits, today: (today, before), shown: Self.shown)
            let best = await LiftBests.make(earlier)
            let whole = await ExerciseHistory.figures(earlier, since: .distantPast)
            guard !Task.isCancelled else { return }
            log = recent
            bests = best
            figures = whole
            compared = ComparedWithCard.rows(whole.steps, bestSets: whole.bestSets, now: before)
            history = earlier
        }
    }

    @ViewBuilder
    private var recent: some View {
        if let log {
            if let date = log.lastDate {
                LastSetsCard(
                    title: today.isEmpty ? "Last time" : "Today",
                    trailing: today.isEmpty
                        ? date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
                        : "vs last time, \(date.formatted(.dateTime.month(.abbreviated).day()))",
                    rows: log.last, footer: recordLine ?? (today.isEmpty ? log.heldText : nil),
                    footerIsRecord: recordLine != nil)
            }
            if !log.rows.isEmpty {
                sectionTitle("Every session", trailing: String(localized: "Est. max"))
                SessionDotList(log: log)
            }
        }
    }

    /// "Record: 335 × 8." when a set logged today is the heaviest ever done for its reps.
    private var recordLine: String? {
        guard let bests else { return nil }
        let records = LiftLog.work(today).filter { set in
            guard let load = set.loadLb, let reps = set.reps else { return false }
            let best = bests.rows.first { $0.reps == reps }?.loadLb
            return best.map { load > $0 } ?? false
        }
        guard let set = records.max(by: { ($0.loadLb ?? 0) < ($1.loadLb ?? 0) }), let load = set.loadLb else {
            return nil
        }
        return "Record: \(loadText(load)) × \(set.reps ?? 0)."
    }

    @ViewBuilder
    private var progress: some View {
        let steps = figures.steps
        if steps.count >= LiftPageFigures.lineFrom, let first = steps.first, let last = steps.last {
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
        if !compared.isEmpty {
            sectionTitle("Compared with", trailing: String(localized: "Est. max added"))
            ComparedWithCard(rows: compared)
        }
    }

    @ViewBuilder
    private var records: some View {
        if let bests {
            if let top = bests.top { BestsTopCard(top: top) }
            if !bests.rows.isEmpty {
                sectionTitle("Best at each rep count")
                RepBestsCard(bests: bests)
            }
            if !bests.weights.isEmpty {
                sectionTitle("Your top weights", trailing: String(localized: "Times lifted"))
                WeightCountsCard(weights: bests.weights)
            }
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s2)
            if let trailing {
                Text(verbatim: trailing).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.top, Space.s2)
    }
}
