import Charts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Program › Reports: every finished week's numbers, worked out on the phone
/// so they show with no AI, with the AI's check-in for the week when one was
/// saved, and the AI's block reviews.
public struct ReportsScreen: View {
    @Environment(\.modelContext) private var context
    @Query(ReportQuery.all()) private var saved: [SavedReport]
    @State private var weeks: [WeekReport] = []

    public init() {}

    public var body: some View {
        List {
            if weeks.isEmpty && saved.isEmpty {
                ContentUnavailableView(
                    "No finished weeks yet", systemImage: "chart.bar",
                    description: Text("Each week's numbers show here once it ends.")
                )
                .listRowBackground(Color.clear)
            }
            if !weeks.isEmpty {
                Section {
                    chart.listRowBackground(Palette.surface1)
                } header: {
                    SectionLabel("Working sets per week")
                }
            }
            let blocks = saved.filter { $0.kind == .block }
            if !blocks.isEmpty {
                Section {
                    ForEach(blocks) { report in
                        NavigationLink(value: report) {
                            row(title: report.periodLabel, detail: report.headline, numbers: nil)
                        }
                        .listRowBackground(Palette.surface1)
                    }
                } header: {
                    SectionLabel("Block reviews")
                }
            }
            if !weeks.isEmpty {
                Section {
                    ForEach(weeks) { week in weekRow(week).listRowBackground(Palette.surface1) }
                } header: {
                    SectionLabel("Weeks")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Reports")
        .navigationDestination(for: SavedReport.self) { ReportScreen(report: $0) }
        // Worked out when the saved reports change or the screen opens, never in `body`.
        .onChange(of: saved.map(\.id), initial: true) { weeks = ReportQuery.weeks(in: context) }
    }

    /// The last twelve finished weeks; the newest in blue, earlier ones in
    /// the control fill, so the latest week reads first.
    private var chart: some View {
        let shown = Array(weeks.prefix(12).reversed())
        let latest = shown.last?.id
        return Chart(shown) { week in
            BarMark(x: .value("Week", week.start, unit: .weekOfYear), y: .value("Sets", week.workingSets))
                .foregroundStyle(week.id == latest ? Palette.accent : Palette.fillControlStrong)
                .clipShape(.rect(cornerRadius: 3))
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink2)
            }
        }
        .frame(height: 120)
        .padding(.vertical, Space.s2)
        .accessibilityLabel("Working sets per week for the last \(shown.count) weeks")
        .accessibilityChartDescriptor(
            ChartAudio(
                title: String(localized: "Working sets per week"), measure: String(localized: "Working sets"),
                unit: String(localized: "sets"),
                points: shown.map { ChartAudio.Point(date: $0.start, value: Double($0.workingSets)) },
                continuous: false))
    }

    @ViewBuilder
    private func weekRow(_ week: WeekReport) -> some View {
        let numbers = Self.numbers(week)
        let title = "Week of \(week.start.formatted(.dateTime.month(.abbreviated).day()))"
        if let id = week.checkInID, let report = saved.first(where: { $0.id == id }) {
            NavigationLink(value: report) {
                row(title: title, detail: "\(report.author): \(report.headline)", numbers: numbers)
            }
        } else {
            row(title: title, detail: nil, numbers: numbers)
        }
    }

    /// "4 sessions · 52 sets".
    static func numbers(_ week: WeekReport) -> String {
        let sessions = week.workouts == 1 ? "1 session" : "\(week.workouts) sessions"
        return "\(sessions) · \(week.workingSets) sets"
    }

    /// A title over the AI's line, with the week's numbers on the right.
    private func row(title: String, detail: String?, numbers: String?) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetCallout).foregroundStyle(Palette.ink)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
                }
            }
            Spacer(minLength: Space.s2)
            if let numbers {
                Text(verbatim: numbers).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
