import Contracts
import Foundation
import SwiftData
import os

/// What a program's run came to, for All programs and a finished program:
/// workouts logged on it against those planned, and the weeks it ran.
public struct ProgramRun: Equatable, Sendable {
    /// Finished workouts logged on the program's days.
    public let done: Int
    /// Days a week × weeks: every workout the plan asked for.
    public let planned: Int
    /// Weeks it ran: all of them once finished, the week it stopped once replaced.
    public let weeksRun: Int
    /// Hard sets a week in its latest version.
    public let setsAWeek: Int

    public init(done: Int, planned: Int, weeksRun: Int, setsAWeek: Int) {
        self.done = done
        self.planned = planned
        self.weeksRun = weeksRun
        self.setsAWeek = setsAWeek
    }

    /// The workouts to say beside its plates: as many as the plates show, once they are read. A day trained twice in a
    /// week is one plate, so the count never passes what was planned.
    public func done(byWeek: [Int]?) -> Int {
        guard let byWeek, !byWeek.isEmpty else { return min(done, planned) }
        return byWeek.reduce(0, +)
    }

    /// Counts the program's own workouts, never reading them, so a list of programs opens inside a tap.
    @MainActor
    public static func of(_ program: Program, in context: ModelContext) -> ProgramRun {
        let plan = program.current?.plan
        let weeks = plan?.weeks ?? 0
        let stopped = program.endedAt.flatMap { program.calendar?.week(of: $0) } ?? weeks
        var done = 0
        do {
            done = try context.fetchCount(WorkoutQuery.completed(programID: program.id))
        } catch {
            Logger(subsystem: "app.topset.Topset", category: "program-run")
                .error("Could not count workouts: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "program-run.count")
        }
        return ProgramRun(
            done: done,
            planned: (plan?.days.count ?? 0) * weeks,
            weeksRun: min(max(1, stopped), weeks),
            setsAWeek: plan?.days.reduce(0) { $0 + PlanText.sets(in: $1) } ?? 0)
    }
}

extension ProgramRun {
    /// How many of its days each week of every program had done, week 1 first, by program id. Years of workouts are
    /// read for it, once for all the programs, so it runs off the main thread.
    @concurrent
    public static func doneByWeek(in container: ModelContainer) async -> [String: [Int]] {
        let context = ModelContext(container)
        let programs = Diagnostics.attempt { try context.fetch(ProgramQuery.all()) } ?? []
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completedOnPrograms) } ?? []
        let logged = Dictionary(grouping: workouts.map { LoggedDay($0) }, by: \.programID)
        var weeks: [String: [Int]] = [:]
        for program in programs {
            let log = ProgramLog(programID: program.id, logged: logged[program.id] ?? [])
            weeks[program.id] = program.calendar?.doneByWeek(days: program.current?.plan.days ?? [], log: log)
        }
        return weeks
    }
}

extension WorkoutQuery {
    /// Finished workouts logged on any program's days.
    static var completedOnPrograms: FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        return FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == status && $0.programID != nil })
    }

    /// Finished workouts logged on one program's days.
    public static func completed(programID: String) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        let id: String? = programID
        return FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == status && $0.programID == id })
    }
}
