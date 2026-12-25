import Contracts
import DesignSystem
import Store
import SwiftUI

/// The week after a long break on the program's page: two sets of each lift a
/// workout, and the day all of them are back.
extension ProgramScreen {
    /// The easy week is on now, and selected.
    var isEasyWeek: Bool {
        guard let currentWeek, week == currentWeek else { return false }
        return program.calendar?.isEasy(week: week) == true
    }

    /// The program's stacks step aside for the week's own: one for each workout, then the first with every set.
    func easyWeek(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let next = week < plan.weeks ? week + 1 : nil
        return VStack(alignment: .leading, spacing: 0) {
            SetStacks(easyStacks(plan, calendar: calendar))
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if let next { Text("An easy week, then week \(next)") } else { Text("An easy week") }
                }
                .font(.topsetTitle2).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                Text(verbatim: easyDetail(plan, calendar: calendar))
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(Space.s4)
            Divider()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func easyDetail(_ plan: ProgramSpec, calendar: ProgramCalendar) -> String {
        guard week < plan.weeks, let first = firstDay(ofWeek: week + 1, plan, calendar: calendar) else {
            return String(localized: "Two sets of each lift.")
        }
        let day = first.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return String(localized: "All your sets are back on \(day).")
    }

    /// The first day the week trains, or the day it starts for a program on any days.
    private func firstDay(ofWeek week: Int, _ plan: ProgramSpec, calendar: ProgramCalendar) -> Date? {
        let dates = plan.days.compactMap { $0.weekday.map { calendar.date(week: week, weekday: $0) } }
        return dates.min() ?? calendar.firstDate(week: week)
    }

    private func easyStacks(_ plan: ProgramSpec, calendar: ProgramCalendar) -> [SetStacks.Workout] {
        let days = calendar.inWeekOrder(plan.days)
        let done = calendar.done(
            week: week, days: plan.days, log: ProgramLog(programID: program.id, workouts: workouts))
        // Solid for the ones done and the next one.
        let next = days.first { done[$0.dayKey] == nil }?.dayKey
        let easy = days.enumerated().map { index, day in
            let date = day.weekday.map { calendar.date(week: week, weekday: $0) }
            return SetStacks.Workout(
                sets: ProgramCalendar.easySets, label: Self.easyLabel(date, place: index + 1),
                isSolid: done[day.dayKey] != nil || day.dayKey == next)
        }
        guard week < plan.weeks, let first = firstDay(ofWeek: week + 1, plan, calendar: calendar) else { return easy }
        let most = days.flatMap(\.prescriptions).map(\.sets).max() ?? ProgramCalendar.easySets
        let label = first.formatted(.dateTime.month(.abbreviated).day())
        return easy + [SetStacks.Workout(sets: most, label: label, isSolid: false)]
    }

    private static func easyLabel(_ date: Date?, place: Int) -> String {
        guard let date else { return String(localized: "Day \(place)") }
        return Calendar.current.isDateInToday(date)
            ? String(localized: "Today") : date.formatted(.dateTime.weekday(.abbreviated))
    }
}
