import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: what to do again next")
struct WorkoutLogNextAgainTests {
    let container: ModelContainer
    let log: WorkoutLog
    let start = Date(timeIntervalSince1970: 1_790_000_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout of three working sets of one lift, `day` days in.
    private func train(_ name: String?, _ exerciseID: String, day: Int) throws -> Workout {
        let exercise = try #require(Catalog.exercise(exerciseID))
        let date = start.addingTimeInterval(Double(day) * 86_400)
        let workout = name.map { log.start(name: $0, at: date) } ?? log.start(at: date)
        let entry = log.add(exercise, to: workout, for: nil)
        for set in entry.orderedSets where set.type != .warmup {
            log.update(set, loadLb: 185, reps: 8)
            log.log(set, via: .row, restSeconds: 0, at: date)
        }
        _ = log.finish(workout, at: date.addingTimeInterval(3_600))
        return workout
    }

    private func recent() throws -> [Workout] {
        try container.mainContext.fetch(WorkoutQuery.completed())
    }

    @Test("with two workouts in turn, it offers the one trained longest ago")
    func rotation() throws {
        _ = try train("Upper", "barbell-bench-press", day: 0)
        let lower = try train("Lower", "back-squat", day: 2)
        _ = try train("Upper", "barbell-bench-press", day: 4)
        let next = try #require(log.nextAgain(from: recent(), for: nil))
        #expect(next.workoutID == lower.id)
        #expect(next.day.name == "Lower")
        #expect(next.day.prescriptions.map(\.exerciseID) == ["back-squat"])
        #expect(next.isNamed)
    }

    @Test("a workout given up weeks ago isn't part of the rotation")
    func givenUp() throws {
        _ = try train("Arms", "dumbbell-curl", day: 0)
        let upper = try train("Upper", "barbell-bench-press", day: 30)
        let next = log.nextAgain(from: try recent(), for: nil)
        #expect(next?.workoutID == upper.id)
    }

    @Test("a workout never named is offered without one, and an empty log offers nothing")
    func unnamed() throws {
        #expect(log.nextAgain(from: [], for: nil) == nil)
        _ = try train(nil, "barbell-bench-press", day: 0)
        let next = log.nextAgain(from: try recent(), for: nil)
        #expect(next?.isNamed == false)
    }

    @Test("starting it opens the same lifts, and a running workout is never replaced")
    func starts() throws {
        let past = try train("Upper", "barbell-bench-press", day: 0)
        let workout = try #require(log.again(past.id, for: nil, at: start.addingTimeInterval(3 * 86_400)))
        #expect(workout.id != past.id)
        #expect(workout.orderedExercises.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(log.again(past.id, for: nil)?.id == workout.id)
    }
}
