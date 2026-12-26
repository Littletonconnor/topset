import Contracts
import Foundation
import SwiftData
import Training

/// A lifter three weeks into a muscle program whose bench hasn't moved: the
/// sets are hard and well rested and body weight is climbing, so what is left
/// is that six chest sets a week are too few.
extension DemoSeed {
    static func runStuckProgram(
        _ habits: Habits = .init(stuck: "barbell-bench-press"), for athlete: Athlete, in context: ModelContext,
        at now: Date
    ) {
        athlete.goal = habits.goal
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        guard let startOn = calendar.date(byAdding: .day, value: -21, to: monday) else { return }
        let program = ProgramBook(context: context).start(benchProgram(habits.goal), startOn: startOn, at: startOn)
        for week in -4..<0 {
            for day in program.current?.plan.days ?? [] {
                let offset = week * 7 + (day.weekday.flatMap(Weekday.allCases.firstIndex) ?? 0)
                guard let date = calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: monday) else {
                    continue
                }
                log(day, in: context, at: date) { $0 == habits.stuck ? 0 : Double((week + 4) * 5) }
            }
        }
        weighIns(from: monday, days: 42, weekly: 0.5, in: context)
    }

    /// Four weeks into gaining, at close to three times the pace to aim for.
    static func gainTooFast(in context: ModelContext, at now: Date, defaults: UserDefaults) {
        weighIns(from: now, days: 28, weekly: 1.4, in: context)
        guard let began = Calendar.iso.date(byAdding: .day, value: -28, to: now) else { return }
        WeightGoal(.gain, startLb: 177.4, advanced: false, at: began).save(defaults)
    }

    /// The bench hurt a shoulder a week ago, so an easier press stands in: Today asks whether it's better.
    static func hurtShoulder(in context: ModelContext, at now: Date, defaults: UserDefaults) {
        guard let hurtAt = Calendar.iso.date(byAdding: .day, value: -WayBack.days, to: now) else { return }
        var lift = SoreLift(
            id: "barbell-bench-press", spot: .shoulder, insteadID: "neutral-grip-dumbbell-bench-press", askAt: now)
        let book = ProgramBook(context: context)
        if let program = book.activeProgram() {
            book.standIn(for: &lift, in: program, at: hurtAt)
        }
        lift.loadLb = 195
        lift.save(defaults, at: now)
    }

    /// Every morning for `days` up to `end`, `weekly` pounds up each week.
    private static func weighIns(from end: Date, days: Int, weekly: Double, in context: ModelContext) {
        for day in -days..<0 {
            guard let date = Calendar.iso.date(byAdding: DateComponents(day: day, hour: 6), to: end) else {
                continue
            }
            context.insert(
                BodyMetric(
                    MetricRecord(
                        type: .bodyweightLb, value: 183 + Double(day) / 7 * weekly, measuredAt: date,
                        localDate: LocalDate.string(for: date), deleted: false)))
        }
    }

    /// - Parameter gained: pounds a lift is up since the first week.
    private static func log(
        _ day: ProgramDay, in context: ModelContext, at date: Date, gained: (String) -> Double
    ) {
        let log = WorkoutLog(context: context)
        let workout = log.start(day, for: Profile(context: context).current(), at: date)
        for (position, lift) in workout.orderedExercises.enumerated() {
            guard let first = stuckLoads[lift.exerciseID] else { continue }
            for (index, set) in lift.orderedSets.enumerated() {
                set.completedAt = date.addingTimeInterval(Double(position * 16 + index * 4 + 1) * 60)
                guard set.type == .working else { continue }
                set.loadLb = first + gained(lift.exerciseID)
                set.reps = 6
                set.rpe = 9
            }
        }
        _ = log.finish(workout, at: date.addingTimeInterval(62 * 60))
    }

    private static let stuckLoads: [String: Double] = [
        "barbell-bench-press": 195, "barbell-row": 155, "lat-pulldown": 130, "overhead-press": 105,
        "back-squat": 235, "romanian-deadlift": 185, "leg-press": 320, "seated-leg-curl": 90,
    ]

    private static func benchProgram(_ goal: Goal) -> ProgramSpec {
        let days: [(String, Weekday, [String])] = [
            ("Lower A", .mon, ["back-squat", "romanian-deadlift", "seated-leg-curl"]),
            ("Upper A", .tue, ["barbell-bench-press", "barbell-row", "overhead-press"]),
            ("Lower B", .thu, ["leg-press", "romanian-deadlift", "seated-leg-curl"]),
            ("Upper B", .fri, ["barbell-bench-press", "lat-pulldown", "overhead-press"]),
        ]
        return ProgramSpec(
            name: "Upper Lower", goal: goal.rawValue, weeks: 8, deload: PlanDeload(weeks: [8]),
            days: days.map { name, weekday, lifts in
                ProgramDay(
                    dayKey: "", name: name, weekday: weekday,
                    prescriptions: lifts.map { id in
                        Prescription(
                            slotKey: "", exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 10), target: .rpe,
                            rpe: WireRange(min: 8, max: 9), restSeconds: 180)
                    })
            })
    }
}
