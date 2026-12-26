import Contracts
import Foundation
import SwiftData
import Training

/// The stuck seed's program with six weeks of nights and runs beside it, for
/// the week's answers about sleep and cardio.
extension DemoSeed {
    /// What the last two weeks were like. The four before them had 7 hours a night and 12 miles a week.
    struct Habits {
        var goal: Goal
        /// The lift that stays where it was.
        var stuck: String?
        /// Minutes a night.
        var slept: Int
        var miles: Double

        /// The scenario's own; nil for one without nights and runs.
        init?(_ scenario: Scenario) {
            switch scenario {
            case .shortSleep: self.init(stuck: "back-squat", slept: 5 * 60 + 50)
            case .moreRuns: self.init(stuck: "back-squat", miles: 21)
            // A strength program: a muscle one this short always has another lift to offer.
            case .allGood: self.init(goal: .strength)
            default: return nil
            }
        }

        init(goal: Goal = .muscle, stuck: String? = nil, slept: Int = 7 * 60, miles: Double = 12) {
            self.goal = goal
            self.stuck = stuck
            self.slept = slept
            self.miles = miles
        }
    }

    /// Days from Monday of the week's four runs.
    private static let runDays = [1, 2, 5, 6]

    static func runWithHabits(_ habits: Habits, for athlete: Athlete, in context: ModelContext, at now: Date) {
        runStuckProgram(habits, for: athlete, in: context, at: now)
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        for day in -42...6 {
            // Up at 6:30, a few minutes either way.
            let morning = DateComponents(day: day, hour: 6, minute: 30 + abs(day) % 3 * 5)
            guard let woke = calendar.date(byAdding: morning, to: monday), woke < now else { continue }
            let slept = Double((day >= -14 ? habits.slept : 7 * 60) + abs(day) % 5 * 10 - 20)
            context.insert(
                BodyMetric(
                    MetricRecord(
                        type: .sleepMin, value: slept, measuredAt: woke, localDate: LocalDate.string(for: woke),
                        deleted: false)))
        }
        let log = WorkoutLog(context: context)
        for week in -6..<0 {
            let miles = (week >= -2 ? habits.miles : 12) / Double(runDays.count)
            for day in runDays {
                let evening = DateComponents(day: week * 7 + day, hour: 17)
                guard let start = calendar.date(byAdding: evening, to: monday) else { continue }
                log.logRun(
                    RunEntry(
                        exerciseID: RunExercises.outdoor, startedAt: start, metres: miles * RunUnit.mi.metres,
                        seconds: miles * 540))
            }
        }
    }
}
