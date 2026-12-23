import Contracts
import Foundation
import Store
import SwiftData

/// What Start workout starts when the lifter asks from outside the app, with
/// no card to read first: the same day Today's card would start.
public enum TodayStart: Equatable {
    /// Today's planned day, or the next one of a program on any days.
    case day(ProgramDay)
    /// A lifter without a program: an empty workout to add lifts to.
    case empty
    /// Nothing planned today (a rest day, today's done, a program ended or
    /// still to begin): Today opens, where each choice is one tap.
    case choose

    public static func resolve(in context: ModelContext, now: Date = .now) -> TodayStart {
        let book = ProgramBook(context: context)
        guard let program = book.activeProgram() else { return .empty }
        // Two weeks reach back past the start of any program week.
        let twoWeeks = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now)
        let recent = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: twoWeeks)) } ?? []
        let changes = book.datedChanges(in: program, from: now, to: now)
        let today = HomeToday.resolve(
            program: program.current?.plan, calendar: program.calendar,
            log: ProgramLog(programID: program.id, workouts: recent),
            at: HomeToday.Moment(now: now, changes: changes))
        return switch today {
        case .today(let day, _), .upNext(let day, _, _): .day(day)
        case .noProgram: .empty
        case .ended, .startsLater, .done, .rest, .off, .weekDone: .choose
        }
    }
}
