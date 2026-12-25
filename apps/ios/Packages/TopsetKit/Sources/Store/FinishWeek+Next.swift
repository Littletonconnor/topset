import Contracts
import Foundation
import SwiftData

extension FinishWeek {
    /// The program's next workout: its name, and its day when the program sets one.
    public struct NextWorkout: Equatable, Sendable {
        public let name: String
        public let date: Date?
        /// It is in an easy week: two sets of each lift.
        public let isEasy: Bool

        public init(name: String, date: Date?, isEasy: Bool = false) {
            self.name = name
            self.date = date
            self.isEasy = isEasy
        }
    }

    /// The next day still to do, from tomorrow on, where the week's moves and
    /// rest days leave it. A program on any days names the day and no date.
    @MainActor
    static func nextWorkout(in program: Program, book: ProgramBook, now: Date) -> NextWorkout? {
        guard let running = book.running(program, now: now) else { return nil }
        let calendar = running.calendar
        if ProgramCalendar.runsOnAnyDays(running.days) {
            return running.calendar.upNext(running.days, log: running.log, from: now)
                .map {
                    NextWorkout(name: $0.day.name, date: nil, isEasy: calendar.isEasy(week: calendar.week(of: $0.date)))
                }
        }
        let ahead = WorkoutReminderPlan(program: running, trainingDays: [], minutes: 12 * 60)
            .reminders(now: now, trainedToday: true)
        return ahead.lazy.compactMap { ahead in
            ahead.day.map {
                NextWorkout(name: $0, date: ahead.at, isEasy: calendar.isEasy(week: calendar.week(of: ahead.at)))
            }
        }.first
    }
}
