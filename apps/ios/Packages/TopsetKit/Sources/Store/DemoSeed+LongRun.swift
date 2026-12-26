import Contracts
import Foundation
import SwiftData
import Training

/// A lifter who runs: a long run on today's weekday every week and two short
/// ones between, beside four days of lifting whose first leg day is tomorrow.
extension DemoSeed {
    /// Days from the start of the program week, which opens the day after the long run.
    private static let split: [(name: String, offset: Int, lifts: [String])] = [
        ("Lower A", 0, ["back-squat", "romanian-deadlift", "leg-press", "seated-leg-curl"]),
        ("Upper A", 1, ["barbell-bench-press", "barbell-row", "overhead-press", "lat-pulldown"]),
        ("Lower B", 3, ["deadlift", "leg-press", "leg-extension", "standing-calf-raise"]),
        ("Upper B", 4, ["incline-barbell-bench-press", "seated-cable-row", "lat-pulldown", "dumbbell-curl"]),
    ]

    static func runLongBeforeLegs(in context: ModelContext, at now: Date) {
        let calendar = Calendar.iso
        let today = calendar.startOfDay(for: now)
        guard let startOn = calendar.date(byAdding: .day, value: -27, to: today) else { return }
        let days = split.map { day in
            let date = calendar.date(byAdding: .day, value: day.offset, to: startOn) ?? startOn
            let weekday = Weekday.allCases[(calendar.component(.weekday, from: date) + 5) % 7]
            return ProgramDay(
                dayKey: "", name: day.name, weekday: weekday,
                prescriptions: day.lifts.map {
                    Prescription(
                        slotKey: "", exerciseID: $0, sets: 3, reps: WireRange(min: 6, max: 10), target: .rpe,
                        restSeconds: 150)
                })
        }
        let program = ProgramBook(context: context).start(
            ProgramSpec(name: "Upper Lower", goal: "strength", weeks: 8, days: days), startOn: startOn, at: startOn)
        for week in 0..<4 {
            for (day, place) in zip(program.current?.plan.days ?? [], split) {
                let at = DateComponents(day: week * 7 + place.offset, hour: 7)
                if let date = calendar.date(byAdding: at, to: startOn) {
                    train(day, with: WorkoutLog(context: context), at: date)
                }
            }
        }
        let log = WorkoutLog(context: context)
        for weeksAgo in 0..<4 {
            for (miles, daysBefore) in [(9.0, 0), (3.1, 2), (3.1, 4)] {
                let at = DateComponents(day: -weeksAgo * 7 - daysBefore, hour: 8)
                guard let morning = calendar.date(byAdding: at, to: today) else { continue }
                // Opened before eight, today's run is still behind the lifter.
                let start =
                    daysBefore + weeksAgo == 0 ? max(today, min(morning, now.addingTimeInterval(-5400))) : morning
                log.logRun(
                    RunEntry(
                        exerciseID: RunExercises.outdoor, startedAt: start, metres: miles * RunUnit.mi.metres,
                        seconds: miles * 560))
            }
        }
    }
}
