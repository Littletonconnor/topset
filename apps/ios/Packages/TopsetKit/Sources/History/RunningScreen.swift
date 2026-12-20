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
    @State private var runs: [RunSummary]?
    @State private var opened: RunSummary?
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Running").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                if let runs {
                    if runs.isEmpty {
                        ContentUnavailableView(
                            "Your runs show here", systemImage: "figure.run",
                            description: Text("Log a run, or let runs your watch saves to Apple Health come in."))
                    } else {
                        week(runs)
                        paceChart(runs)
                        RecordsCard(records: LiftRecords(cells: cells(runs)))
                        list(runs)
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
        runs = await RunQuery.load(from: context.container)
    }

    /// This week's distance as the one big number, with how many runs.
    private func week(_ runs: [RunSummary]) -> some View {
        let monday = LocalDay.weekStart(LocalDate.string(for: .now))
        let thisWeek = runs.filter { $0.localDate >= monday }
        let metres = thisWeek.map(\.metres).reduce(0, +)
        return VStack(alignment: .leading, spacing: Space.s1) {
            Text("This week").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Text(verbatim: scale.text(metres)).numberStyle(.hero).foregroundStyle(Palette.ink)
            Text(thisWeek.count == 1 ? "1 run" : "\(thisWeek.count) runs")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    /// The mile (or km) time of each timed run, with faster at the top.
    @ViewBuilder
    private func paceChart(_ runs: [RunSummary]) -> some View {
        let points = runs.compactMap { run in run.pace(unit).map { (run.startedAt, $0, run.id) } }
        if points.count >= 2 {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(unit == .mi ? "Mile time" : "Km time").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Chart(points, id: \.2) { point in
                    LineMark(x: .value("Day", point.0), y: .value("Pace", point.1))
                        .foregroundStyle(Palette.accent)
                    PointMark(x: .value("Day", point.0), y: .value("Pace", point.1))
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

    private func cells(_ runs: [RunSummary]) -> [LiftRecords.Cell] {
        let records = RunRecords.of(runs.map(\.input), unit: unit)
        let newest = runs.first?.localDate
        var cells: [LiftRecords.Cell] = []
        func day(_ localDate: String) -> String {
            LocalDate.date(from: localDate).map(LiftRecords.day) ?? localDate
        }
        if let split = records.fastestSplit {
            cells.append(
                .init(
                    title: String(localized: unit == .mi ? "Fastest mile" : "Fastest km"), value: timeText(split.value),
                    unit: nil, detail: day(split.localDate), isNew: split.localDate == newest))
        }
        if let fiveK = records.efforts.first(where: { $0.key == .fiveK }) {
            cells.append(
                .init(
                    title: fiveK.key.title, value: timeText(fiveK.value), unit: nil, detail: day(fiveK.localDate),
                    isNew: fiveK.localDate == newest))
        }
        if let longest = records.longest {
            cells.append(
                .init(
                    title: String(localized: "Longest run"), value: scale.text(longest.value), unit: nil,
                    detail: day(longest.localDate), isNew: longest.localDate == newest))
        }
        return cells
    }

    private func list(_ runs: [RunSummary]) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Runs").font(.topsetHeadline).foregroundStyle(Palette.ink)
            VStack(spacing: 0) {
                ForEach(Array(runs.prefix(50).enumerated()), id: \.element.id) { index, run in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    Button {
                        opened = run
                    } label: {
                        row(run)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }

    private func row(_ run: RunSummary) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: scale.text(run.metres)).font(.topsetBody.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(verbatim: LiftRecords.day(run.startedAt) + " · " + run.name)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer()
            if let pace = run.pace(unit) {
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
