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
                    chart
                } header: {
                    SectionLabel("Working sets per week")
                }
            }
            let blocks = saved.filter { $0.kind == .block }
            if !blocks.isEmpty {
                Section {
                    ForEach(blocks) { report in
                        NavigationLink(value: report) { row(title: report.periodLabel, detail: report.headline) }
                    }
                } header: {
                    SectionLabel("Block reviews")
                }
            }
            if !weeks.isEmpty {
                Section {
                    ForEach(weeks) { week in weekRow(week) }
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

    private var chart: some View {
        Chart(weeks.prefix(12).reversed()) { week in
            BarMark(x: .value("Week", week.start, unit: .weekOfYear), y: .value("Sets", week.workingSets))
                .foregroundStyle(Palette.accent)
        }
        .frame(height: 140)
        .accessibilityLabel("Working sets per week for the last \(min(12, weeks.count)) weeks")
    }

    @ViewBuilder
    private func weekRow(_ week: WeekReport) -> some View {
        let numbers = Text(
            "\(week.workouts) workouts · \(week.workingSets) sets · \(week.tonnageLb.formatted(.number.precision(.fractionLength(0)))) lb"
        )
        if let id = week.checkInID, let report = saved.first(where: { $0.id == id }) {
            NavigationLink(value: report) { row(title: week.label, detail: report.headline, numbers: numbers) }
        } else {
            row(title: week.label, detail: nil, numbers: numbers)
        }
    }

    private func row(title: String, detail: String?, numbers: Text? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetCallout).foregroundStyle(Palette.ink)
            if let numbers { numbers.font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2) }
            if let detail { Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.accentText) }
        }
        .accessibilityElement(children: .combine)
    }
}
