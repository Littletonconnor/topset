import Contracts
import Foundation
import SwiftData

/// The end of two weeks without a workout. The usual reminders stop there, and
/// one more offers the easier workout Today will have ready; then Topset is
/// quiet until the lifter trains again.
public struct Comeback: Sendable {
    /// The first day that counts as away.
    let from: Date
    /// The days to come back to: the program's, or the last workout to do again. Empty when Today has nothing easier.
    let days: [ProgramDay]

    public init(from: Date, days: [ProgramDay]) {
        self.from = from
        self.days = days
    }

    /// The one reminder, on the first training day from then on; nil once it has been and gone.
    func reminder(
        minutes: Int, trainingDays: [Weekday], now: Date, calendar: Calendar
    ) -> WorkoutReminderPlan.Reminder? {
        let set = days.compactMap(\.weekday)
        let weekdays = set.isEmpty ? trainingDays : set
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)),
                weekdays.contains(WorkoutReminderPlan.weekday(of: date, calendar: calendar)),
                let day = ProgramCalendar.comeback(days, on: date, calendar: calendar)
            else { continue }
            guard let at = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date),
                at > now
            else { return nil }
            return WorkoutReminderPlan.Reminder(
                at: at, day: day.name == WorkoutLog.unnamed ? nil : day.name,
                easyMinutes: ShortWorkout.wholeMinutes(day.eased))
        }
        return nil
    }
}

extension ProgramBook {
    /// When the lifter will have been away two weeks if they don't train before then, and what they would come
    /// back to. Nil before a first workout with no program.
    public func comeback(for athlete: Athlete) -> Comeback? {
        if let program = activeProgram(), let calendar = program.calendar {
            guard let last = lastTrained(in: calendar), let from = Self.away(from: last) else { return nil }
            let returns = layoff(of: program, at: from) != nil
            return Comeback(from: from, days: returns ? program.current?.plan.days ?? [] : [])
        }
        if let start = waitingProgram()?.calendar?.runs.last?.from {
            return Self.away(from: start).map { Comeback(from: $0, days: []) }
        }
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        guard let last = Diagnostics.attempt({ try context.fetch(newest) })?.first?.startedAt,
            let from = Self.away(from: last)
        else { return nil }
        let rotation = Double(WorkoutLog.rotationDays) * 86_400
        let span = DateInterval(start: last.addingTimeInterval(-rotation), end: last.addingTimeInterval(1))
        let recent = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? []
        let next = WorkoutLog(context: context).nextAgain(from: recent, for: athlete, at: from)
        return Comeback(from: from, days: next.map { [$0.day] } ?? [])
    }

    private static func away(from last: Date) -> Date? {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: layoffDays, to: calendar.startOfDay(for: last))
    }
}
