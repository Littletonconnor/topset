import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Every week of a program with a check-in, newest first, with its dates and
/// how many of its days were trained. A row opens that week's check-in.
struct CheckInsScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @State private var openCheckIn: Int?
    /// Days trained in each week, counted once as the page opens; nil until then.
    @State private var trained: [Int: Int]?

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    program.current?.plan.leadLift ?? "barbell-row", title: Text("How each week went"),
                    detail: Text(verbatim: program.name)))
            Section {
                ForEach(CheckInBuilder.weeks(of: program), id: \.self) { week in
                    Button {
                        openCheckIn = week
                    } label: {
                        row(week).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Check-ins")
        .task { trained = await CheckInBuilder.daysTrained(in: context.container, programID: program.id) }
        .navigationDestination(item: $openCheckIn) { week in
            CheckInLoader(programID: program.id, week: week, onRoute: onRoute)
        }
    }

    private func row(_ week: Int) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Week \(week)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let calendar = program.calendar {
                    Text(
                        verbatim: DateRangeText.days(
                            from: calendar.firstDate(week: week), to: calendar.lastDate(week: week))
                    )
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: Space.s2)
            if let trained, let planned = program.current?.plan.days.count {
                Text("\(trained[week] ?? 0) of \(planned) days")
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            Chevron()
        }
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
