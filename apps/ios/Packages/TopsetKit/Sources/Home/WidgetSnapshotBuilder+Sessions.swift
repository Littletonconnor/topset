import Activities
import Contracts
import Foundation
import Store

/// The sessions ahead, so a widget moves on to the next one by itself: past
/// midnight, past a missed day and into the program that starts next.
extension WidgetSnapshotBuilder {
    /// How far ahead the snapshot looks.
    static let daysAhead = 14

    private struct Planned {
        let program: Program
        let next: HomeToday.Next
        var week: Int { max(1, program.calendar?.week(of: next.date) ?? 1) }
    }

    /// What Next workout shows on each day of the next two weeks, as Today
    /// would pick it, by date: a day moved or rested counts as it was changed, and
    /// each lift shows the load its workout opens with. A program that waits
    /// for its first day takes over from then.
    static func sessions(
        in book: ProgramBook, running: Program?, logged: [LoggedDay], now: Date
    ) -> [WidgetSnapshot.Session] {
        let waiting = book.waitingProgram()
        let handover = waiting?.calendar?.firstDay ?? .distantFuture
        let planned =
            [running, waiting].compactMap(\.self)
            .flatMap { ahead(in: $0, book: book, logged: logged, now: now) }
            .filter { $0.next.date < handover || $0.program.id == waiting?.id }
        // One read of the lifts' numbers for each week, not each day.
        let book = book.readingOnce()
        let opened = Dictionary(grouping: planned) { "\($0.program.id) \($0.week)" }.mapValues { days in
            book.opening(days.map(\.next.day), in: days[0].program, week: days[0].week)
        }
        return planned.map { one in
            let day = opened["\(one.program.id) \(one.week)"]?[one.next.day.dayKey]?.day ?? one.next.day
            return session(
                day, on: LocalDate.string(for: one.next.date),
                week: one.program.calendar?.weekText(one.week))
        }
    }

    /// One program's sessions, each once. On any days a workout is due every
    /// day until it is done, except on a day that already had one.
    private static func ahead(in program: Program, book: ProgramBook, logged: [LoggedDay], now: Date) -> [Planned] {
        guard let days = program.current?.plan.days, let schedule = program.calendar else { return [] }
        let log = ProgramLog(programID: program.id, logged: logged)
        let end = Calendar.current.date(byAdding: .day, value: daysAhead, to: now) ?? now
        let changes = book.datedChanges(in: program, from: now, to: end)
        let trainedToday = schedule.done(week: schedule.week(of: now), days: days, log: log).values
            .contains(schedule.startOfDay(now))
        let first = ProgramCalendar.runsOnAnyDays(days) && trainedToday ? 1 : 0
        var found: [Planned] = []
        for offset in first..<daysAhead {
            guard let date = Calendar.current.date(byAdding: .day, value: offset, to: now),
                let next = HomeToday.upNext(days, calendar: schedule, log: log, at: .init(now: date, changes: changes))
            else { break }
            if found.last?.next != next { found.append(Planned(program: program, next: next)) }
        }
        return found
    }
}
