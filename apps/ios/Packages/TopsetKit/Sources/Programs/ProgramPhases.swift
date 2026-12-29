import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData

/// Every phase of a program as one picture and one list show them: read when
/// the workouts or the program change, never in `body`.
struct ProgramPhases: Equatable {
    struct Part: Equatable, Identifiable {
        /// The program the phase is.
        let id: String
        let name: String
        let number: Int
        let weeks: Int
        /// The workouts its week asks for.
        let planned: Int
        let easy: Set<Int>
        /// The workouts done in each of its weeks.
        let done: [Int]
        /// Those with a new best.
        let best: [Int]
        let liftID: String?
        /// "Back Squat 4 × 6–8".
        let work: String?
        let first: Date
        let last: Date
        let status: Program.Status
        /// The week it is in, once it has started.
        let week: Int?
        /// The weeks of the phases before it.
        let before: Int
    }

    let parts: [Part]

    /// Nil for a program with one phase.
    /// - Parameter bests: "2026-12-22" for each day with a new best.
    static func read(of program: Program, bests: Set<String> = [], in context: ModelContext) -> ProgramPhases? {
        let phases = ProgramBook(context: context).phases(of: program)
        guard phases.count > 1 else { return nil }
        var before = 0
        let parts = phases.compactMap { phase -> Part? in
            guard let plan = phase.current?.plan, let calendar = phase.calendar, let place = phase.phase else {
                return nil
            }
            defer { before += plan.weeks }
            let counted = counted(phase, over: calendar, bests: bests, context)
            return Part(
                id: phase.id, name: place.name, number: place.number, weeks: plan.weeks, planned: plan.days.count,
                easy: Set(plan.deload?.weeks ?? []), done: counted.done,
                best: counted.best,
                liftID: plan.leadLift, work: PlanText.lead(plan.days), first: calendar.firstDay,
                last: calendar.lastDate(week: plan.weeks), status: phase.status,
                week: calendar.hasStarted() ? calendar.currentWeek() : nil, before: before)
        }
        return ProgramPhases(parts: parts)
    }

    /// The workouts done in each week, and those with a new best.
    private static func counted(
        _ phase: Program, over calendar: ProgramCalendar, bests: Set<String>, _ context: ModelContext
    ) -> (done: [Int], best: [Int]) {
        let zeros = Array(repeating: 0, count: calendar.weeks)
        let none = (done: zeros, best: zeros)
        // One that waits has nothing to read.
        guard let plan = phase.current?.plan, phase.status != .waiting, !phase.neverRan else { return none }
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: calendar.interval)) } ?? []
        let log = ProgramLog(programID: phase.id, workouts: workouts)
        let done = calendar.doneByWeek(days: plan.days, log: log)
        guard done.count == plan.weeks else { return none }
        return (done, calendar.bestByWeek(days: plan.days, log: log, bests: bests))
    }

    /// The calendar's week now, counting through every phase; nil while none runs.
    var current: Int? {
        guard let part = parts.first(where: { $0.status == .active }), let week = part.week else { return nil }
        return part.before + week
    }

    func part(_ program: Program) -> Part? { parts.first { $0.id == program.id } }

    /// The phase after the program's own, while it waits for it to end.
    func next(after program: Program) -> Part? {
        guard let own = part(program) else { return nil }
        return parts.first { $0.number > own.number && $0.status == .waiting }
    }

    /// The phase a week falls in, counting through all of them, and its number there.
    func place(ofWeek week: Int) -> (part: Part, week: Int)? {
        parts.last { week > $0.before }.map { ($0, week - $0.before) }
    }
}

extension ProgramPhases.Part {
    /// "Now" is said beside it, so a running phase says when it ends: "Ends Sun, Jan 31", "Starts Mon, Feb 1" or
    /// "Jan 4 – 31". One whose day has gone by, for a lifter back from time off, has no date yet.
    func when(now: Date = .now) -> String {
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        switch status {
        case .active: return String(localized: "Ends \(last.formatted(style))")
        case .waiting where first > now: return String(localized: "Starts \(first.formatted(style))")
        case .waiting: return String(localized: "Starts when the phase before it ends")
        case .inactive, .ended: return DateRangeText.days(from: first, to: last)
        }
    }
}
