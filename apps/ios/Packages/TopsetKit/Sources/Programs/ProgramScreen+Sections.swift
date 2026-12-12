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
                    Image(systemName: "sparkles")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.accentText)
                        .frame(width: 28, height: 28)
                        .background(Palette.surface2, in: .circle)
                        .accessibilityHidden(true)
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

    /// "Starts Monday 14 December" before the first day.
    var startsText: Text? {
        guard let calendar = program.calendar, !calendar.hasStarted() else { return nil }
        return Text("Starts \(calendar.start, format: .dateTime.weekday(.wide).day().month(.wide))")
    }

    func weekDays(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let deload = PlanWeek.deload(in: plan, week: week)
        let done = Set(workouts.map { "\($0.localDate) \($0.name)" })
        let first = calendar.date(week: week, weekday: .mon)
        let last = calendar.date(week: week, weekday: .sun)
        return VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: week == currentWeek ? "This week" : "Week \(week)")
                    .font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                Text("\(first, format: .dateTime.month(.abbreviated).day()) – \(last, format: .dateTime.day())")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            VStack(spacing: 0) {
                ForEach(Array(plan.days.enumerated()), id: \.element.id) { index, day in
                    if index > 0 { Divider().padding(.leading, Space.s4 + 40 + Space.s3) }
                    ProgramDayRow(
                        day: day,
                        date: day.weekday.map { calendar.date(week: week, weekday: $0) },
                        done: isDone(day, calendar: calendar, done: done),
                        deload: deload
                    ) { openDay = day }
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }

    /// - Parameter done: "2026-12-07 Push A" for each finished workout.
    private func isDone(_ day: ProgramDay, calendar: ProgramCalendar, done: Set<String>) -> Bool {
        guard let weekday = day.weekday else { return false }
        let date = LocalDate.string(for: calendar.date(week: week, weekday: weekday))
        return done.contains("\(date) \(day.name)")
    }

    /// The plan in two lines: goal and days a week, then how weights go up.
    func about(_ plan: ProgramSpec) -> some View {
        let goal = plan.goal.prefix(1).uppercased() + plan.goal.dropFirst()
        let days = plan.days.count == 1 ? "1 day a week" : "\(plan.days.count) days a week"
        let deload = plan.deload == nil ? "No deload" : "Deload: \(PlanText.deload(plan.deload).lowercased())"
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text("About this plan").font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(goal) · \(plan.weeks) weeks · \(days)").font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: "\(PlanText.progression(plan.progression)) · \(deload)")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }

    func dayScreen(_ day: ProgramDay) -> some View {
        let deload = program.current.flatMap { PlanWeek.deload(in: $0.plan, week: week) }
        let weekday = day.weekday.map { "\($0.name) · " } ?? ""
        return DayScreen(
            day: day,
            eyebrow: "\(weekday)Week \(week)\(deload == nil ? "" : " · deload")",
            deload: deload,
            onStart: isActive ? { onRoute(.startDay(day)) } : nil,
            onExercise: { onRoute(.exercise(id: $0)) }
        )
    }
}
