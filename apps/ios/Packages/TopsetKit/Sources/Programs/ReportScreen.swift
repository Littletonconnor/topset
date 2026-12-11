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
            if !report.lifts.isEmpty {
                Section {
                    ForEach(report.lifts, id: \.exerciseID) { lift in
                        LabeledContent {
                            Text(verbatim: lift.comment).foregroundStyle(Palette.ink2)
                        } label: {
                            Text(verbatim: Catalog.exercise(lift.exerciseID)?.name ?? lift.exerciseID)
                        }
                    }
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
        .onAppear { ReportQuery.markSeen(report, in: context) }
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
