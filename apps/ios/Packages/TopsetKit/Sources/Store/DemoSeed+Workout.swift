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

    /// A lift of every kind, by what its sets record.
    static let everyKind = [
        "barbell-bench-press", "barbell-row", "push-up", "assisted-dip", "plank", "weighted-plank",
        "farmer-s-carry", "rowing-machine",
    ]

    /// One lift of each kind with two sets filled in, warm-ups on the bench,
    /// and the row and push-up a superset. Nothing is logged yet.
    static func startEveryKind(for athlete: Athlete, in context: ModelContext, at now: Date) {
        // A rest that ends with a sound asks to send notifications, over the workout.
        athlete.preferences?.notifyRestDone = false
        let log = WorkoutLog(context: context)
        let workout = log.start(name: "Every kind", at: now)
        let lifts = everyKind.compactMap(Catalog.exercise).map { log.add($0, to: workout, for: athlete) }
        for lift in lifts {
            for set in lift.orderedSets.filter({ $0.type.isWork }).dropFirst(2) { log.delete(set) }
            for set in lift.orderedSets { fill(set, of: lift, with: log) }
        }
        // Warm-ups on the bench alone, whatever the lifter's history plans.
        for lift in lifts { log.setWarmUps(lift, on: false) }
        if let bench = lifts.first {
            log.addSet(to: bench, warmup: true)
            log.addSet(to: bench, warmup: true)
        }
        log.arrangeSuperset(Array(lifts.dropFirst().prefix(2)), restSeconds: 90)
    }

    /// The numbers a set needs to log, where it has none yet.
    private static func fill(_ set: WorkoutSet, of lift: WorkoutExercise, with log: WorkoutLog) {
        switch Catalog.exercise(lift.exerciseID)?.tracking ?? .weightReps {
        case .weightReps: log.update(set, loadLb: set.loadLb ?? 135, reps: set.reps ?? 8)
        case .reps: log.update(set, loadLb: nil, reps: set.reps ?? 12)
        case .assistedReps: log.update(set, loadLb: set.loadLb ?? 40, reps: set.reps ?? 8)
        case .time: log.measure(set, durationS: 30, distanceM: nil)
        case .weightTime:
            log.update(set, loadLb: set.loadLb ?? 25, reps: nil)
            log.measure(set, durationS: 30, distanceM: nil)
        case .weightDistance:
            log.update(set, loadLb: set.loadLb ?? 70, reps: nil)
            log.measure(set, durationS: nil, distanceM: 40)
        case .distanceTime: log.measure(set, durationS: 240, distanceM: 1000)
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
