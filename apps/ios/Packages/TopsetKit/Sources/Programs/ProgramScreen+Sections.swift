import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

extension ProgramScreen {
    /// Who built it, then its name as the large title.
    var header: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s2) {
                if program.origin != Actor.you.name {
                    AIMark(client: program.origin.lowercased(), size: 28)
                }
                Text(verbatim: originLine).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: program.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, Space.s2)
    }

    /// "Built by Claude · version 2".
    private var originLine: String {
        let version = program.current.map { " · version \($0.number)" } ?? ""
        return program.originText + version
    }

    /// The calendar's week now, while this program is in use and has started.
    var currentWeek: Int? {
        guard isActive, let calendar = program.calendar, calendar.hasStarted() else { return nil }
        return calendar.currentWeek()
    }

    func weekDays(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let deload = PlanWeek.deload(in: plan, week: week)
        let done = calendar.done(
            week: week, days: plan.days, log: ProgramLog(programID: program.id, workouts: workouts))
        let first = calendar.firstDate(week: week)
        let last = calendar.lastDate(week: week)
        return VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: week == currentWeek ? "This week" : "Week \(week)")
                    .font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                Text(verbatim: DateRangeText.days(from: first, to: last))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            VStack(spacing: 0) {
                ForEach(Array(calendar.inWeekOrder(plan.days).enumerated()), id: \.element.id) { index, day in
                    if index > 0 { Divider().padding(.leading, Space.s4 + 40 + Space.s3) }
                    ProgramDayRow(
                        day: day,
                        date: day.weekday.map { calendar.date(week: week, weekday: $0) },
                        place: day.weekday == nil ? index + 1 : nil,
                        done: done[day.dayKey] != nil,
                        thisWeek: DayWeek(
                            day: day, deload: deload,
                            changes: program.overrides(week: week, dayKey: day.dayKey).flatMap(\.changes))
                    ) { openDay = day }
                }
            }
            .cardSurface()
        }
    }

    /// The plan in two lines: goal and days a week, then how weights go up.
    func about(_ plan: ProgramSpec) -> some View {
        let goal = plan.goal.prefix(1).uppercased() + plan.goal.dropFirst()
        let days =
            plan.schedule == .anyDays || ProgramCalendar.runsOnAnyDays(plan.days)
            ? "\(plan.days.count) a week, any days"
            : plan.days.count == 1 ? "1 day a week" : "\(plan.days.count) days a week"
        let deload = plan.deload == nil ? "No deload" : "Deload: \(PlanText.deload(plan.deload).lowercased())"
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text("About this plan").font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(goal) · \(plan.weeks) weeks · \(days)").font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: "\(PlanText.progression(plan.progression)) · \(deload)")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if plan.ramp {
                    Text(verbatim: PlanText.ramp(true))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .cardSurface()
        }
    }

    func dayScreen(_ day: ProgramDay) -> some View {
        DayScreen(program: program, day: day, week: week, onRoute: onRoute)
    }
}
