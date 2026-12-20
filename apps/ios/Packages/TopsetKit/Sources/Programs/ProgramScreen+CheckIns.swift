import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The program's block, behind two rows under the week: Goals, the set each
/// main lift is working toward, and Check-ins, every finished week's read.
/// Each opens its own page, so the week stays the first thing on the screen.
extension ProgramScreen {
    /// Goals and Check-ins, once either has something to open.
    @ViewBuilder
    var blockSection: some View {
        let weeks = CheckInBuilder.weeks(of: program)
        let goalsRow = showsGoalsRow
        if goalsRow || !weeks.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("This block").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    if goalsRow {
                        blockRow("Goals", systemImage: "flag", detail: goalsText) { showingGoals = true }
                    }
                    if goalsRow, !weeks.isEmpty { Divider().padding(.leading, Space.s4 + 30 + Space.s3) }
                    if !weeks.isEmpty {
                        blockRow("Check-ins", systemImage: "checklist", detail: Self.checkInsLine(weeks)) {
                            showingCheckIns = true
                        }
                    }
                }
                .cardSurface()
            }
            .onChange(of: goalsKey, initial: true) { goalsText = goalsLine }
        }
    }

    /// Changes when a goal is set or removed, or the program's dates move.
    private var goalsKey: [String] {
        blockGoals.compactMap(\.exerciseID) + [
            program.startedOn, "\(program.resumes.count)", "\(program.calendar?.weeks ?? 0)",
        ]
    }

    /// Goals once set; before that, while the block runs and has a main lift to set one on.
    private var showsGoalsRow: Bool {
        if !blockGoals.isEmpty { return true }
        guard isActive, !startsLater, let version = program.current else { return false }
        return !CheckInBuilder.mainLifts(version.plan).isEmpty
    }

    /// "Back Squat, Deadlift · by Jan 17", or the ask to set them.
    private var goalsLine: String {
        let names = blockGoals.compactMap { $0.exerciseID.map(Catalog.name) }
        let end = program.calendar.map { $0.lastDate(week: $0.weeks) }
        return Self.goalsLine(names: names, by: end)
    }

    /// The lifts with a goal and the block's last day; with none yet, what the row does.
    static func goalsLine(names: [String], by end: Date?) -> String {
        guard !names.isEmpty else { return String(localized: "A set to hit on each main lift") }
        let lifts = names.formatted(.list(type: .and))
        guard let end else { return lifts }
        return "\(lifts) · by \(end.formatted(.dateTime.month(.abbreviated).day()))"
    }

    /// "Week 2 is the latest", from the weeks newest first.
    static func checkInsLine(_ weeks: [Int]) -> String {
        guard let latest = weeks.first else { return "" }
        return String(localized: "Week \(latest) is the latest")
    }

    private func blockRow(
        _ title: LocalizedStringKey, systemImage: String, detail: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                RowIcon(systemImage)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
                }
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// A week's check-in, worked out off the main actor as the page opens.
struct CheckInLoader: View {
    let programID: String
    let week: Int
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) private var context
    @State private var checkIn: WeeklyCheckIn?

    var body: some View {
        Group {
            if let checkIn {
                CheckInScreen(checkIn: checkIn, onRoute: onRoute)
            } else {
                Palette.bg.ignoresSafeArea()
            }
        }
        .task {
            checkIn = await CheckInBuilder.build(in: context.container, programID: programID, week: week, at: .now)
        }
    }
}
