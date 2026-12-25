import Contracts
import Foundation

/// A workout reminder as it is sent: when, its words, and where the day can move from the Lock Screen.
public struct ReminderNote: Equatable, Sendable {
    /// Tomorrow, for a day that can still run then this week.
    public struct Move: Equatable, Sendable {
        public let dayKey: String
        /// "2026-12-29".
        public let to: String

        public init(dayKey: String, to: String) {
            self.dayKey = dayKey
            self.to = to
        }
    }

    public let at: Date
    public let title: String
    public let body: String
    public let move: Move?

    public init(at: Date, title: String, body: String, move: Move?) {
        self.at = at
        self.title = title
        self.body = body
        self.move = move
    }
}

extension ProgramBook {
    /// The reminders in words. A day's first one says the lift it opens with
    /// and its set; the same day a week on names the lift alone, because the
    /// weight will have moved by then.
    /// - Parameter again: the workout to do again, for a lifter with no program.
    func notes(for reminders: [WorkoutReminderPlan.Reminder], again: ProgramDay?) -> [ReminderNote] {
        let programs = [waitingProgram(), activeProgram()].compactMap(\.self)
        var said: Set<String> = []
        return reminders.map { reminder in
            let title = ReminderText.title(reminder)
            if let minutes = reminder.easyMinutes {
                return ReminderNote(at: reminder.at, title: title, body: ReminderText.easy(minutes), move: nil)
            }
            guard let program = programs.first(where: { $0.calendar?.isInProgram(reminder.at) == true }),
                let day = program.current?.plan.days.first(where: { $0.name == reminder.day })
            else {
                let isFirst = said.insert("").inserted
                let next = isFirst ? again.flatMap { $0.name == WorkoutLog.unnamed ? nil : $0.name } : nil
                let body = next.map { String(localized: "\($0) is next") } ?? String(localized: "Tap to start.")
                return ReminderNote(at: reminder.at, title: title, body: body, move: nil)
            }
            let first =
                said.insert(day.dayKey).inserted
                ? opening(day, in: program, on: reminder.at).day.prescriptions.first.map(ReminderText.first)
                : day.prescriptions.first.map { String(localized: "\(Catalog.name($0.exerciseID)) first") }
            return ReminderNote(
                at: reminder.at, title: title, body: first ?? String(localized: "Tap to start."),
                move: move(day, from: reminder.at, in: program, taken: reminders.map(\.at)))
        }
    }

    /// Tomorrow, when it is still this week of a program on set days and has no workout of its own.
    private func move(_ day: ProgramDay, from date: Date, in program: Program, taken: [Date]) -> ReminderNote.Move? {
        let clock = Calendar.current
        guard day.weekday != nil, let weeks = program.calendar,
            let tomorrow = clock.date(byAdding: .day, value: 1, to: date),
            weeks.isInProgram(tomorrow), weeks.week(of: tomorrow) == weeks.week(of: date),
            !taken.contains(where: { clock.isDate($0, inSameDayAs: tomorrow) })
        else { return nil }
        return ReminderNote.Move(dayKey: day.dayKey, to: LocalDate.string(for: tomorrow))
    }

    /// Moves a day from its reminder, for this week only. Nothing happens when it was done or changed meanwhile.
    public func move(_ move: ReminderNote.Move, at now: Date = .now) {
        guard let program = activeProgram(), let date = LocalDate.date(from: move.to),
            let day = program.current?.plan.days.first(where: { $0.dayKey == move.dayKey }),
            let running = running(program, now: now), running.calendar.week(of: date) == running.calendar.week(of: now),
            running.toDo(week: running.calendar.week(of: now)).contains(where: { $0.dayKey == day.dayKey })
        else { return }
        _ = fix(day, .move(to: date), in: program, at: now)
    }
}
