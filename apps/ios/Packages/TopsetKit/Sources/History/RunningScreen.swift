import Charts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Running, the page every run leads to: this week's distance, the mile time
/// run by run (faster is up), the running records and every run, newest
/// first. Runs logged by hand and runs from Apple Health read the same. The
/// runs load off the main thread; the page draws at once.
struct RunningScreen: View {
    @Environment(\.modelContext) private var context
    @State private var page: RunningPage?
    @State private var opened: RunSummary?
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Running").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                if let page {
                    if page.runs.isEmpty {
                        ContentUnavailableView(
                            "Your runs show here", systemImage: "figure.run",
                            description: Text("Log a run, or let runs your watch saves to Apple Health come in."))
                    } else {
                        week(page)
                        paceChart(page.paces)
                        RecordsCard(
                            records: LiftRecords(
                                cells: page.records.map {
                                    LiftRecords.Cell(
                                        title: $0.title, value: $0.value, unit: nil, detail: $0.detail, isNew: $0.isNew)
                                }))
                        list(page.runs)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(String(localized: "Running"), after: 48)
        .background(Palette.bg)
        .navigationDestination(item: $opened) { RunScreen(run: $0) }
        .task { await load() }
    }

    private func load() async {
        let runs = await RunQuery.load(from: context.container)
        page = await RunningPage.of(runs, unit: unit, today: LocalDate.string(for: .now))
    }

    /// This week's distance as the one big number, with how many runs.
    private func week(_ page: RunningPage) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("This week").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Text(verbatim: scale.text(page.weekMetres)).numberStyle(.hero).foregroundStyle(Palette.ink)
            Text(page.weekRuns == 1 ? "1 run" : "\(page.weekRuns) runs")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    /// The mile (or km) time of each timed run, with faster at the top.
    @ViewBuilder
    private func paceChart(_ points: [RunningPage.Pace]) -> some View {
        if points.count >= 2 {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(unit == .mi ? "Mile time" : "Km time").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Chart(points) { point in
                    LineMark(x: .value("Day", point.date), y: .value("Pace", point.seconds))
                        .foregroundStyle(Palette.accent)
                    PointMark(x: .value("Day", point.date), y: .value("Pace", point.seconds))
                        .foregroundStyle(Palette.accent).symbolSize(24)
                }
                .chartYScale(domain: .automatic(includesZero: false, reversed: true))
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel { if let seconds = value.as(Double.self) { Text(verbatim: timeText(seconds)) } }
                    }
                }
                .frame(height: 160)
                .accessibilityLabel(Text(unit == .mi ? "Mile time, each run" : "Km time, each run"))
            }
            .padding(Space.s4)
            .cardSurface()
        }
    }

    private func list(_ runs: [RunSummary]) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Runs").font(.topsetHeadline).foregroundStyle(Palette.ink)
            VStack(spacing: 0) {
                ForEach(Array(runs.enumerated()), id: \.element.id) { index, run in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    Button {
                        opened = run
                    } label: {
                        row(run, pace: page?.pace[run.id])
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }

    private func row(_ run: RunSummary, pace: Double?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: scale.text(run.metres)).font(.topsetBody.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(verbatim: LiftRecords.day(run.startedAt) + " · " + run.name)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer()
            if let pace {
                Text(verbatim: "\(timeText(pace)) /\(unit.rawValue)").monospacedDigit()
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.ink3)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

/// Everything the Running page draws, worked out once per load off the main actor.
nonisolated struct RunningPage: Sendable {
    /// One record: what LiftRecords.Cell draws.
    struct Record: Sendable {
        let title: String
        let value: String
        let detail: String
        let isNew: Bool
    }

    struct Pace: Identifiable, Sendable {
        let id: String
        let date: Date
        /// Seconds per mile or km.
        let seconds: Double
    }

    let runs: [RunSummary]
    let weekMetres: Double
    let weekRuns: Int
    /// Oldest first, for the chart.
    let paces: [Pace]
    /// Each run's mile (or km) time, by workout id.
    let pace: [String: Double]
    let records: [Record]

    @concurrent
    static func of(_ runs: [RunSummary], unit: RunUnit, today: String) async -> RunningPage {
        let monday = LocalDay.weekStart(today)
        let thisWeek = runs.filter { $0.localDate >= monday }
        var pace: [String: Double] = [:]
        var paces: [Pace] = []
        for run in runs.reversed() {
            guard let seconds = run.pace(unit) else { continue }
            pace[run.id] = seconds
            paces.append(Pace(id: run.id, date: run.startedAt, seconds: seconds))
        }
        return RunningPage(
            runs: Array(runs.prefix(50)), weekMetres: thisWeek.map(\.metres).reduce(0, +), weekRuns: thisWeek.count,
            paces: paces, pace: pace, records: cells(runs, unit: unit))
    }

    private static func cells(_ runs: [RunSummary], unit: RunUnit) -> [Record] {
        let records = RunRecords.of(runs.map(\.input), unit: unit)
        let scale = DistanceUnit.long
        let newest = runs.first?.localDate
        var cells: [Record] = []
        func day(_ localDate: String) -> String {
            LocalDate.date(from: localDate)?.formatted(.dateTime.day().month(.abbreviated)) ?? localDate
        }
        if let split = records.fastestSplit {
            cells.append(
                .init(
                    title: String(localized: unit == .mi ? "Fastest mile" : "Fastest km"), value: timeText(split.value),
                    detail: day(split.localDate), isNew: split.localDate == newest))
        }
        if let fiveK = records.efforts.first(where: { $0.key == .fiveK }) {
            cells.append(
                .init(
                    title: fiveK.key.title, value: timeText(fiveK.value), detail: day(fiveK.localDate),
                    isNew: fiveK.localDate == newest))
        }
        if let longest = records.longest {
            cells.append(
                .init(
                    title: String(localized: "Longest run"), value: scale.text(longest.value),
                    detail: day(longest.localDate), isNew: longest.localDate == newest))
        }
        return cells
    }
}
