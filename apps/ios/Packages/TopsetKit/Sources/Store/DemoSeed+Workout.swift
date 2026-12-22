import Contracts
import Foundation
import SwiftData
import Training

/// Workouts under way, for the lifters whose app reopens on one.
extension DemoSeed {
    /// Today's upper day, started 20 minutes ago, with two bench sets logged.
    static func startUpperDay(for athlete: Athlete, in context: ModelContext, at now: Date) {
        let log = WorkoutLog(context: context)
        let started = now.addingTimeInterval(-20 * 60)
        let workout = log.start(name: "Upper", at: started)
        guard let bench = Catalog.exercise("barbell-bench-press"), let row = Catalog.exercise("barbell-row") else {
            return
        }
        let entry = log.add(bench, to: workout, for: athlete)
        log.add(row, to: workout, for: athlete)
        for (index, set) in entry.orderedSets.filter({ $0.type == .working }).prefix(2).enumerated() {
            log.log(set, via: .row, restSeconds: 0, at: started.addingTimeInterval(Double(index + 1) * 4 * 60))
        }
    }

    /// Today's day under way: the first lift's warm-ups and two working sets
    /// logged, the rest timer running and the third set filled in.
    static func startStoreDay(for athlete: Athlete, in context: ModelContext, at now: Date) {
        let weekday = Calendar.iso.component(.weekday, from: now)
        let days = ProgramBook(context: context).activeProgram()?.current?.plan.days ?? []
        guard let day = days.first(where: { $0.weekday.map(gregorian) == weekday }) else { return }
        // A rest that ends with a sound asks to send notifications, over the screen being photographed.
        athlete.preferences?.notifyRestDone = false
        let log = WorkoutLog(context: context)
        let started = now.addingTimeInterval(-14 * 60)
        let lift = log.start(day, for: athlete, at: started).orderedExercises.first
        let sets = lift?.orderedSets ?? []
        for set in sets.filter({ $0.type == .warmup }) {
            log.log(set, via: .row, restSeconds: 0, at: started.addingTimeInterval(120))
        }
        for (index, set) in sets.filter({ $0.type == .working }).prefix(2).enumerated() {
            log.rate(set, rpe: Double(7 + index))
            log.log(set, via: .row, restSeconds: 180, at: now.addingTimeInterval(Double(index - 1) * 210 - 25))
        }
    }

    /// Calendar's number for a weekday: 1 is Sunday.
    private static func gregorian(_ weekday: Weekday) -> Int {
        ((Weekday.allCases.firstIndex(of: weekday) ?? 0) + 1) % 7 + 1
    }
}
