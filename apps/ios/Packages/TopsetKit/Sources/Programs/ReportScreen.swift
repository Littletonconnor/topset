import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of the AI's check-ins or block reviews, in the order it wrote them:
/// headline, each lift, volume, recovery, what carries forward, and next.
/// Opening it takes its card off Home.
public struct ReportScreen: View {
    let report: SavedReport
    @Environment(\.modelContext) private var context
    @State private var figures: ReportFigures?

    public init(report: SavedReport) {
        self.report = report
    }

    public var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Space.s1) {
                    SectionLabel(
                        verbatim: "\(report.kindTitle) · \(report.periodLabel) · \(report.author)", accent: true)
                    Text(verbatim: report.headline)
                        .font(.topsetTitle2)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Color.clear)
            }
            if let figures {
                Section {
                    HStack(spacing: Space.s2) {
                        StatTile("Sessions", value: "\(figures.sessions)", delta: figures.sessionsDelta)
                        StatTile("Sets", value: "\(figures.sets)")
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
            }
            if !report.lifts.isEmpty {
                Section {
                    ForEach(report.lifts, id: \.exerciseID) { lift in liftRow(lift) }
                } header: {
                    SectionLabel("Lifts")
                }
            }
            paragraph("Volume", report.volume)
            paragraph("Recovery", report.recovery)
            if !report.carryForward.isEmpty {
                Section {
                    ForEach(report.carryForward, id: \.self) { Text(verbatim: $0) }
                } header: {
                    SectionLabel("Carry forward")
                }
            }
            paragraph("Next", report.next)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(report.kindTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            ReportQuery.markSeen(report, in: context)
            let weeks = ReportQuery.weeks(in: context, from: report.periodFrom, to: report.periodTo)
            figures = ReportFigures(
                weeks: weeks, from: report.periodFrom, to: report.periodTo, weekly: report.kind == .weekly)
        }
    }

    /// The lift's drawing and name, and the AI's line about it.
    private func liftRow(_ lift: SavedReportRecord.Lift) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: lift.comment).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func paragraph(_ title: LocalizedStringKey, _ text: String?) -> some View {
        if let text, !text.isEmpty {
            Section {
                Text(verbatim: text).font(.topsetBody).foregroundStyle(Palette.ink)
            } header: {
                SectionLabel(title)
            }
        }
    }
}
