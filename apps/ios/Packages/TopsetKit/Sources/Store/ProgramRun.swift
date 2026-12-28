import Contracts
import Foundation
import SwiftData
import os

/// What a program's run came to, for All programs and a finished program:
/// workouts logged on it against those planned, and the weeks it ran.
public struct ProgramRun: Equatable, Sendable {
    /// Finished workouts logged on the program's days.
    public let done: Int
    /// How many of its days each week had done, week 1 first.
    public let doneByWeek: [Int]
    /// Days a week × weeks: every workout the plan asked for.
    public let planned: Int
    /// Weeks it ran: all of them once finished, the week it stopped once replaced.
    public let weeksRun: Int
    /// Hard sets a week in its latest version.
    public let setsAWeek: Int

    public init(done: Int, doneByWeek: [Int] = [], planned: Int, weeksRun: Int, setsAWeek: Int) {
        self.done = done
        self.doneByWeek = doneByWeek
        self.planned = planned
        self.weeksRun = weeksRun
        self.setsAWeek = setsAWeek
    }

    /// Reads the program's own workouts once.
    @MainActor
    public static func of(_ program: Program, in context: ModelContext) -> ProgramRun {
        let plan = program.current?.plan
        let weeks = plan?.weeks ?? 0
        let calendar = program.calendar
        let stopped = program.endedAt.flatMap { calendar?.week(of: $0) } ?? weeks
        var workouts: [Workout] = []
        do {
            workouts = try context.fetch(WorkoutQuery.completed(programID: program.id))
        } catch {
            Logger(subsystem: "app.topset.Topset", category: "program-run")
                .error("Could not read workouts: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "program-run.count")
        }
        return ProgramRun(
            done: workouts.count,
            doneByWeek: calendar?.doneByWeek(
                days: plan?.days ?? [], log: ProgramLog(programID: program.id, workouts: workouts))
                ?? Array(repeating: 0, count: weeks),
            planned: (plan?.days.count ?? 0) * weeks,
            weeksRun: min(max(1, stopped), weeks),
            setsAWeek: plan?.days.reduce(0) { $0 + PlanText.sets(in: $1) } ?? 0)
    }
}

extension WorkoutQuery {
    /// Finished workouts logged on one program's days.
    public static func completed(programID: String) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        let id: String? = programID
        return FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == status && $0.programID == id })
    }
}
