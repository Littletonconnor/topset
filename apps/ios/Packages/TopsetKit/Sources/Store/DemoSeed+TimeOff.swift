import Contracts
import Foundation
import SwiftData

/// Lifters coming back after time away: five weeks of it, and ten days.
extension DemoSeed {
    /// Trained until five weeks ago, with the program running on since.
    static func stopForFiveWeeks(in context: ModelContext, at now: Date) {
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        guard let end = Calendar.iso.date(byAdding: .day, value: -35, to: monday),
            let start = Calendar.iso.date(byAdding: .day, value: -49, to: monday)
        else { return }
        importHistory(csv(now: now, before: end), into: context, at: now)
        runClaudeProgram(startOn: start, in: context, at: now)
    }

    /// Two workouts in each of the program's first three weeks, the last ten days ago, and today the first of week 5.
    static func missAWeek(in context: ModelContext, at now: Date) {
        let today = Calendar.iso.startOfDay(for: now)
        guard let start = Calendar.iso.date(byAdding: .day, value: -28, to: today),
            let end = Calendar.iso.date(byAdding: .day, value: -6, to: today)
        else { return }
        importHistory(csv(now: now, before: end), into: context, at: now)
        runClaudeProgram(startOn: start, in: context, at: now)
        guard let program = ProgramBook(context: context).activeProgram(), let plan = program.current?.plan
        else { return }
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed()) } ?? []
        for (index, workout) in workouts.enumerated() {
            workout.programID = program.id
            workout.dayKey = plan.days[index % 2].dayKey
        }
    }
}
