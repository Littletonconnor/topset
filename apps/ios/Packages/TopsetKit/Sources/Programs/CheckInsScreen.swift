import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Every week of a program with a check-in, newest first, with its dates. A
/// row opens that week's check-in.
struct CheckInsScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @State private var openCheckIn: Int?

    var body: some View {
        List {
            Section {
                ForEach(CheckInBuilder(context: context).weeks(of: program), id: \.self) { week in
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
        .navigationDestination(item: $openCheckIn) { week in
            CheckInLoader(programID: program.id, week: week, onRoute: onRoute)
        }
    }

    private func row(_ week: Int) -> some View {
        HStack {
            Text(verbatim: String(localized: "Week \(week)")).font(.topsetBody).foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s3)
            if let calendar = program.calendar {
                Text(
                    verbatim: DateRangeText.days(
                        from: calendar.firstDate(week: week), to: calendar.lastDate(week: week))
                )
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Chevron()
        }
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
