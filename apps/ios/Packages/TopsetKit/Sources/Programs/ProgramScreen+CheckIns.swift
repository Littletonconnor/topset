import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The program's Goals and Check-ins: the set each main lift is working
/// toward this block, with Edit, then every finished week's check-in.
extension ProgramScreen {
    /// Goals once set; before that, while the block runs, one card to set them.
    @ViewBuilder
    var goalsSection: some View {
        if !blockGoals.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Goals").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.s2)
                    if isActive {
                        Button("Edit") { showingGoals = true }
                    }
                }
                VStack(spacing: 0) {
                    ForEach(Array(blockGoals.enumerated()), id: \.element.id) { index, goal in
                        if index > 0 { Divider().padding(.leading, Space.s4) }
                        goalRow(goal)
                    }
                }
                .cardSurface()
            }
        } else if isActive, !startsLater, program.current.map({ !CheckInBuilder.mainLifts($0.plan).isEmpty }) ?? false {
            EmptyCard(
                systemImage: "flag", title: "Set this block's goals",
                message: "A set to hit on each main lift by the block's end, suggested from your pace."
            ) {
                CardButton("Set goals", .tinted) { showingGoals = true }
            }
        }
    }

    private func goalRow(_ goal: LifterGoal) -> some View {
        HStack {
            Text(verbatim: goal.exerciseID.map(Catalog.name) ?? "").font(.topsetBody).foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s3)
            Text(verbatim: HouseText.set(loadLb: goal.loadLb, reps: goal.reps, rpe: nil))
                .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }

    /// Every week with a check-in, newest first.
    @ViewBuilder
    var checkInsSection: some View {
        let weeks = CheckInBuilder(context: context).weeks(of: program)
        if !weeks.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Check-ins").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(weeks.enumerated()), id: \.element) { index, week in
                        if index > 0 { Divider().padding(.leading, Space.s4) }
                        Button {
                            openCheckIn = week
                        } label: {
                            checkInRow(week).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
        }
    }

    private func checkInRow(_ week: Int) -> some View {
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
        .padding(.horizontal, Space.s4)
        .frame(minHeight: HitTarget.min)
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
