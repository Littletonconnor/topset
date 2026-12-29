import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

extension ProgramScreen {
    /// Selects the calendar's week now.
    func showThisWeek() {
        let now = program.calendar?.currentWeek() ?? 1
        week = now
        followedWeek = now
        nextDay = dayUpNext()
    }

    /// Today's day if it is still to do, else the next one not yet done, with
    /// this week's rest and moved days counted.
    private func dayUpNext() -> ProgramDay? {
        guard let plan = program.current?.plan, let calendar = program.calendar else { return nil }
        let log = ProgramLog(programID: program.id, workouts: workouts)
        let changes = ProgramBook(context: context).changesAhead(in: program)
        return calendar.upNext(plan.days, log: log, from: .now, changes: changes)?.day
            ?? ProgramCalendar.day(for: .now, in: plan.days, calendar: calendar)
    }

    /// A screen left open overnight: once today is in a new week, select it,
    /// unless the lifter had moved to another week.
    func followToday() {
        nextDay = dayUpNext()
        let now = program.calendar?.currentWeek() ?? 1
        guard now != followedWeek else { return }
        if week == followedWeek { week = now }
        followedWeek = now
    }

    /// The calendar's week now, while this program is in use and has started.
    var currentWeek: Int? {
        guard isActive, let calendar = program.calendar, calendar.hasStarted() else { return nil }
        return calendar.currentWeek()
    }

    /// The selected week's days, then what the week asks. The pins above pick the week.
    func weekSection(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            weekDays(plan, calendar: calendar).cardSurface()
            if isEasyWeek, week < plan.weeks {
                Button("See week \(week + 1)") { week += 1 }
                    .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
                    .padding(.horizontal, Space.s1)
            }
            if let currentWeek, week != currentWeek {
                Button("Back to this week") { week = currentWeek }
                    .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
                    .padding(.horizontal, Space.s1)
            }
            if !isEasyWeek, let note = PlanWeek.note(plan, week: week) {
                Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    /// "Dec 21 – 27", and once the week is over what was done in it: "Dec 14 – 20 · 4 of 4 workouts".
    func weekDetail(_ plan: ProgramSpec, calendar: ProgramCalendar) -> String {
        let days = DateRangeText.days(from: calendar.firstDate(week: week), to: calendar.lastDate(week: week))
        guard isWeekOver, doneByWeek.indices.contains(week - 1) else { return days }
        return String(localized: "\(days) · \(doneByWeek[week - 1]) of \(plan.days.count) workouts")
    }

    func weekDays(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let deload = calendar.isEasy(week: week) ? nil : PlanWeek.deload(in: plan, week: week)
        let done = calendar.done(
            week: week, days: plan.days, log: ProgramLog(programID: program.id, workouts: workouts))
        let today = Calendar.current.startOfDay(for: .now)
        // A stopped program's days after the stop were never due.
        let until = program.endedAt.map { min($0, today) } ?? today
        let days = week(plan, calendar: calendar, deload: deload)
        // Where a stopped program goes on from.
        let next = week == resumeAt ? days.first { done[$0.day.dayKey] == nil }?.day.dayKey : nil
        return VStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.element.day.id) { index, item in
                if index > 0 { Divider().padding(.leading, Space.s4 + ProgramDayRow.drawing + Space.s3) }
                let (day, date) = (item.day, item.date)
                ProgramDayRow(
                    day: day,
                    date: date,
                    movedFrom: item.movedFrom,
                    place: day.weekday == nil ? index + 1 : nil,
                    order: next == nil || done[day.dayKey] != nil
                        ? nil : day.dayKey == next ? String(localized: "Next up") : String(localized: "After that"),
                    done: done[day.dayKey] != nil,
                    result: results[day.dayKey],
                    missed: next == nil && (date ?? calendar.lastDate(week: week)) < until,
                    thisWeek: item.thisWeek
                ) { openDay = day }
                .contextMenu { if done[day.dayKey] == nil { dayMenu(day, whole: item.thisWeek.whole) } }
            }
        }
    }

    /// A day of the selected week, on the date it runs.
    private struct WeekDay {
        let day: ProgramDay
        let date: Date?
        /// The date it was planned on, once moved.
        let movedFrom: Date?
        let thisWeek: DayWeek
    }

    /// The week's days in the order they run, a moved one on its new date.
    private func week(_ plan: ProgramSpec, calendar: ProgramCalendar, deload: PlanDeload?) -> [WeekDay] {
        let days = calendar.inWeekOrder(plan.days).map { day in
            let planned = day.weekday.map { calendar.date(week: week, weekday: $0) }
            let thisWeek = DayWeek(
                day: day, deload: deload,
                changes: program.overrides(week: week, dayKey: day.dayKey).flatMap(\.changes),
                opening: openings[day.dayKey]?.day, days: plan.days, gym: gym)
            guard case .moved(let to) = thisWeek.whole else {
                return WeekDay(day: day, date: planned, movedFrom: nil, thisWeek: thisWeek)
            }
            return WeekDay(day: day, date: to, movedFrom: planned, thisWeek: thisWeek)
        }
        // Days with no date keep the program's order.
        guard days.allSatisfy({ $0.date != nil }) else { return days }
        return days.sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
    }

    /// Every week of the program is over, rather than stopped part of the way.
    var isFinished: Bool {
        guard !isActive, let calendar = program.calendar else { return false }
        return program.endedAt.map { calendar.week(of: $0) >= calendar.weeks } ?? true
    }

    /// Changes whenever the selected week's sets or loads could: another week,
    /// a new version, a change for one week, or a finished workout.
    var openingsKey: [String] {
        ["\(week)", "\(isActive)", "\(program.current?.number ?? 0)", "\(program.startedOn)", "\(program.status)"]
            + program.overrides.filter(\.isActive).map(\.id).sorted()
            + workouts.map { "\($0.id):\($0.rev)" }
    }

    /// This week's days and the ones ahead at the loads their workouts open
    /// with; a week gone by keeps the plan as written. Days done say their top set.
    func loadOpenings() {
        gym = Profile(context: context).gym
        results = topSets()
        doneByWeek = stacks()
        bestByWeek = stacksWithBests()
        phases = ProgramPhases.read(of: program, bests: bestDays, in: context)
        nextDay = dayUpNext()
        guard isActive, week >= (currentWeek ?? 1), let days = program.current?.plan.days else {
            openings = [:]
            moves = nil
            return
        }
        moves = week == currentWeek ? ProgramBook(context: context).weekMoves(in: program) : nil
        openings = ProgramBook(context: context).opening(days, in: program, week: week)
    }

    private func stacks() -> [Int] {
        guard let days = program.current?.plan.days, let calendar = program.calendar else { return [] }
        return calendar.doneByWeek(days: days, log: ProgramLog(programID: program.id, workouts: workouts))
    }

    /// The days with a new best, read off the main actor: each is measured against the six months before it.
    func loadBests() async {
        guard var span = program.calendar?.interval else { return }
        if let parts = phases?.parts, let first = parts.first?.first, let last = parts.last?.last {
            span = DateInterval(start: min(first, span.start), end: max(last, span.end))
        }
        let read = await TrainedMonthReader(modelContainer: context.container).bestDays(in: span)
        guard read != bestDays else { return }
        bestDays = read
        bestByWeek = stacksWithBests()
        phases = ProgramPhases.read(of: program, bests: read, in: context)
    }

    private func stacksWithBests() -> [Int] {
        guard let days = program.current?.plan.days, let calendar = program.calendar else { return [] }
        return calendar.bestByWeek(
            days: days, log: ProgramLog(programID: program.id, workouts: workouts), bests: bestDays)
    }

    /// "Back Squat 255 × 6" for each of the selected week's days done, by day key.
    private func topSets() -> [String: String] {
        guard let days = program.current?.plan.days, let calendar = program.calendar else { return [:] }
        let done = calendar.done(week: week, days: days, log: ProgramLog(programID: program.id, workouts: workouts))
        return days.reduce(into: [:]) { results, day in
            guard let date = done[day.dayKey] else { return }
            // The same workouts `done` counts: the day's own, and one that names no program but has its name.
            let workout = workouts.first { workout in
                Calendar.current.isDate(workout.startedAt, inSameDayAs: date)
                    && (workout.programID ?? program.id) == program.id
                    && (workout.dayKey ?? day.dayKey) == day.dayKey
                    && (workout.dayKey != nil || workout.name == day.name)
            }
            results[day.dayKey] = workout.flatMap { WorkoutShare.lead($0) }
        }
    }

    func dayScreen(_ day: ProgramDay) -> some View {
        DayScreen(program: program, day: day, week: week, onRoute: onRoute)
    }
}
