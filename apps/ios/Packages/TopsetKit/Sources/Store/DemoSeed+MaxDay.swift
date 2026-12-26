import Contracts
import Foundation
import SwiftData
import Training

/// A lifter most of the way up to a max day: an upper/lower split with every
/// workout done since the build-up started, six weeks before the day.
extension DemoSeed {
    /// Days from the start of the program week, which is six weeks before the max day.
    private static let split: [(name: String, offset: Int, lifts: [(id: String, loadLb: Double)])] = [
        ("Upper A", 1, [("barbell-bench-press", 205), ("barbell-row", 165), ("overhead-press", 115)]),
        ("Lower A", 3, [("deadlift", 335), ("leg-press", 360), ("seated-leg-curl", 90)]),
        ("Lower B", 5, [("back-squat", 255), ("romanian-deadlift", 225), ("leg-extension", 110)]),
        ("Upper B", 6, [("barbell-bench-press", 205), ("lat-pulldown", 150), ("dumbbell-curl", 35)]),
    ]
    private static let lifts = [
        MaxDayRun.Lift(kind: .squat, exerciseID: "back-squat", maxLb: 315),
        MaxDayRun.Lift(kind: .bench, exerciseID: "barbell-bench-press", maxLb: 245),
        MaxDayRun.Lift(kind: .deadlift, exerciseID: "deadlift", maxLb: 410),
    ]

    /// - Parameter daysOut: how far off the max day is today: 0 on it, 8 on the squat's last heavy day.
    static func buildToMaxDay(_ daysOut: Int, in context: ModelContext, at now: Date, defaults: UserDefaults) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard let day = calendar.date(byAdding: .day, value: daysOut, to: today),
            let startOn = calendar.date(byAdding: .day, value: 1 - MaxDay.weeks * 7, to: day)
        else { return }
        let days = split.map { place in
            let date = calendar.date(byAdding: .day, value: place.offset, to: startOn) ?? startOn
            let weekday = Weekday.allCases[(calendar.component(.weekday, from: date) + 5) % 7]
            return ProgramDay(
                dayKey: "", name: place.name, weekday: weekday,
                prescriptions: place.lifts.map {
                    Prescription(
                        slotKey: "", exerciseID: $0.id, sets: 3, reps: WireRange(min: 6, max: 8),
                        target: .load(lb: $0.loadLb), restSeconds: 150)
                })
        }
        let book = ProgramBook(context: context, defaults: defaults)
        let program = book.start(
            ProgramSpec(name: "Upper Lower", goal: "strength", weeks: 8, days: days), startOn: startOn, at: startOn)
        book.startMaxDay(on: day, lifts: lifts, at: startOn)
        for week in 0..<MaxDay.weeks {
            for (planned, place) in zip(program.current?.plan.days ?? [], split) {
                let at = DateComponents(day: week * 7 + place.offset, hour: 7)
                let isOff = program.overrides(week: week + 1, dayKey: planned.dayKey)
                    .contains { $0.changes.contains(.skipDay) }
                guard let date = calendar.date(byAdding: at, to: startOn), date < today, !isOff else { continue }
                train(planned, with: WorkoutLog(context: context, defaults: defaults), at: date)
            }
        }
    }
}
