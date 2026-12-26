import Contracts
import Foundation
import SwiftData
import Training

/// A lifter who has just finished the first four weeks of Strong by Percent:
/// every rep made on three lifts, five where the program asked for three on
/// the squat, and a rep missed on the overhead press.
extension DemoSeed {
    private static let maxes = [
        "back-squat": 315.0, "barbell-bench-press": 245, "deadlift": 410, "overhead-press": 145,
    ]

    static func runPercentProgram(in context: ModelContext, at now: Date) {
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        guard let startOn = calendar.date(byAdding: .day, value: -28, to: monday),
            let written = ReadyProgram.all.first(where: \.isByPercent),
            let ready = ReadyProgram.make(
                written, for: .init(experience: .intermediate, weekdays: ReadyProgram.usualDays(4)))
        else { return }
        let plan = maxes.reduce(ready.plan) { $0.settingMax($1.value, of: $1.key) }
        let program = ProgramBook(context: context).start(plan, startOn: startOn, at: startOn)
        for week in 0..<4 {
            for day in program.current?.plan.days ?? [] {
                let offset = week * 7 + (day.weekday.flatMap(Weekday.allCases.firstIndex) ?? 0)
                guard let date = calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: startOn) else {
                    continue
                }
                train(day, isHeaviest: week == 2, in: context, at: date)
            }
        }
    }

    static func train(_ day: ProgramDay, isHeaviest: Bool = false, in context: ModelContext, at date: Date) {
        let log = WorkoutLog(context: context)
        let workout = log.start(day, for: nil, at: date)
        for lift in workout.orderedExercises {
            let sets = lift.orderedSets.filter { $0.type.isWork }
            for set in sets {
                // Lifts still finding their weight need one to be logged.
                if set.loadLb == nil { set.loadLb = 60 }
                if set.reps == nil { set.reps = 10 }
            }
            if isHeaviest, lift.exerciseID == "back-squat" { sets.last?.reps = 5 }
            if isHeaviest, lift.exerciseID == "overhead-press" { sets.last?.reps = 2 }
            for set in lift.orderedSets { log.log(set, via: .row, restSeconds: 0, at: date) }
        }
        _ = log.finish(workout, at: date.addingTimeInterval(55 * 60))
    }
}
