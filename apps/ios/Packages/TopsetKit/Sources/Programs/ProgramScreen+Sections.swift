import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

extension ProgramScreen {
    /// The program's name as the large title. Who changed what lives in its change log.
    var header: some View {
        Text(verbatim: program.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Space.s2)
    }

    /// The calendar's week now, while this program is in use and has started.
    var currentWeek: Int? {
        guard isActive, let calendar = program.calendar, calendar.hasStarted() else { return nil }
        return calendar.currentWeek()
    }

    /// The block as a climb with week N of M and its dates over the sky, the selected week's days
    /// under it on the same card, then what the week asks. A tap on the climb picks the week.
    /// Before the first day, the start card above holds the climb.
    func weekSection(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(spacing: 0) {
                if !startsLater {
                    ProgramClimb(
                        plan: plan, current: currentWeek, done: isFinished,
                        title: String(localized: "Week \(week) of \(plan.weeks)"),
                        detail: DateRangeText.days(
                            from: calendar.firstDate(week: week), to: calendar.lastDate(week: week)),
                        selected: $week)
                }
                weekDays(plan, calendar: calendar)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            if let currentWeek, week != currentWeek {
                Button("Back to this week") { week = currentWeek }
                    .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
                    .padding(.horizontal, Space.s1)
            }
            if let note = PlanWeek.note(plan, week: week) {
                Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    func weekDays(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let deload = PlanWeek.deload(in: plan, week: week)
        let done = calendar.done(
            week: week, days: plan.days, log: ProgramLog(programID: program.id, workouts: workouts))
        return VStack(spacing: 0) {
            ForEach(Array(calendar.inWeekOrder(plan.days).enumerated()), id: \.element.id) { index, day in
                if index > 0 { Divider().padding(.leading, Space.s4 + ProgramDayRow.drawing + Space.s3) }
                ProgramDayRow(
                    day: day,
                    date: day.weekday.map { calendar.date(week: week, weekday: $0) },
                    place: day.weekday == nil ? index + 1 : nil,
                    done: done[day.dayKey] != nil,
                    thisWeek: DayWeek(
                        day: day, deload: deload,
                        changes: program.overrides(week: week, dayKey: day.dayKey).flatMap(\.changes),
                        opening: openings[day.dayKey]?.day)
                ) { openDay = day }
            }
        }
    }

    /// Every week of the block is over, rather than stopped part of the way.
    var isFinished: Bool {
        guard !isActive, let calendar = program.calendar else { return false }
        return program.endedAt.map { calendar.week(of: $0) >= calendar.weeks } ?? true
    }

    /// Changes whenever the selected week's sets or loads could: another week,
    /// a new version, a change for one week, or a finished workout.
    var openingsKey: [String] {
        ["\(week)", "\(isActive)", "\(program.current?.number ?? 0)", "\(program.startedOn)"]
            + program.overrides.filter(\.isActive).map(\.id).sorted()
            + workouts.map { "\($0.id):\($0.rev)" }
    }

    /// This week's days and the ones ahead at the loads their workouts open
    /// with; a week gone by keeps the plan as written.
    func loadOpenings() {
        guard isActive, week >= (currentWeek ?? 1), let days = program.current?.plan.days else {
            openings = [:]
            return
        }
        openings = ProgramBook(context: context).opening(days, in: program, week: week)
    }

    func dayScreen(_ day: ProgramDay) -> some View {
        DayScreen(program: program, day: day, week: week, onRoute: onRoute)
    }
}
