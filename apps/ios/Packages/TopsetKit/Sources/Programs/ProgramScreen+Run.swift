import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The parts of a program's screen before it starts and after it ends.
extension ProgramScreen {
    /// "Week 1 starts in 2 days", the weeks to come, and the start date in
    /// the native date picker. Picking a day moves the start at once; picking
    /// today starts it.
    var startCard: some View {
        let start = Binding(
            get: { pickedStart ?? program.calendar?.firstDay ?? .now },
            set: { pickedStart = $0 })
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: countdown).font(.topsetTitle3).foregroundStyle(Palette.ink)
            if let plan = program.current?.plan {
                WeekSegments(plan: plan, current: nil, selected: $week)
            }
            StartDateRow(
                date: start, note: StartDateRow.note(for: start.wrappedValue, days: program.current?.plan.days ?? []))
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    /// "Week 1 starts in 2 days", or "tomorrow".
    private var countdown: String {
        guard let first = program.calendar?.firstDay else { return "Week 1" }
        let days =
            Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: first).day ?? 0
        return days == 1 ? "Week 1 starts tomorrow" : "Week 1 starts in \(days) days"
    }

    /// Workouts done out of planned, weeks run and sets a week, then every version.
    var finishedSection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if let run {
                HStack(spacing: Space.s2) {
                    StatTile("Workouts", value: "\(run.done)", unit: "of \(run.planned)")
                    StatTile("Weeks", value: "\(run.weeksRun)")
                    StatTile("Sets a week", value: "\(run.setsAWeek)")
                }
            }
            Button {
                showingVersions = true
            } label: {
                HStack(spacing: Space.s3) {
                    RowIcon("clock.arrow.circlepath")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Every version").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: versionsLine).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                    Chevron()
                }
                .padding(Space.s4)
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
            }
            .buttonStyle(.plain)
        }
    }

    /// "3 versions".
    private var versionsLine: String {
        let count = program.versions.count
        return count == 1 ? "1 version" : "\(count) versions"
    }

    /// Run it again, the one blue action, over Copy.
    var finishedDock: some View {
        VStack(spacing: Space.s2) {
            PrimaryButton("Run it again", systemImage: "play.fill") { onRunAgain(program) }
            SecondaryButton("Copy into a new program", systemImage: "doc.on.doc") { onCopy(program) }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }
}
