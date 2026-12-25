import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A workout cut to the time there is")
struct WorkoutLogShortenTests {
    private let container: ModelContainer
    private let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let defaults = try #require(UserDefaults(suiteName: "shorten-\(UUID().uuidString)"))
        log = WorkoutLog(context: container.mainContext, defaults: defaults)
    }

    private func shape(_ workout: Workout) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: workout.orderedExercises.map { ($0.exerciseID, $0.sets.count) })
    }

    @Test("starts with exactly the lifts and sets Today shows")
    func startsShort() {
        let workout = log.start(ShortWorkoutTests.upper, for: nil, size: .init(minutes: 25))
        #expect(workout.orderedExercises.map(\.exerciseID) == ["barbell-bench-press", "barbell-row", "overhead-press"])
        #expect(workout.orderedExercises.allSatisfy { $0.plannedSets == 2 && $0.sets.count == 2 })
        #expect(workout.orderedExercises.map(\.position) == [1, 2, 3])
    }

    @Test("running late drops what doesn't fit, and All of it puts every lift and set back in place")
    func cutAndUndo() throws {
        let workout = log.start(ShortWorkoutTests.upper, for: nil)
        let before = shape(workout)
        let order = workout.orderedExercises.map(\.id)
        for set in try #require(workout.orderedExercises.first).orderedSets {
            log.update(set, loadLb: 185, reps: 6)
            log.log(set, via: .row, restSeconds: 0)
        }
        let cut = try #require(log.shorten(workout, to: 15))
        #expect(shape(workout)["barbell-bench-press"] == 4)
        #expect(workout.exercises.count < 5)
        #expect(cut.headline.hasSuffix("left out"))
        log.undo(cut)
        #expect(shape(workout) == before)
        #expect(workout.orderedExercises.map(\.id) == order)
        #expect(workout.orderedExercises.map(\.position) == [1, 2, 3, 4, 5])
        #expect(workout.orderedExercises.map(\.plannedSets) == [4, 4, 3, 3, 3])
    }

    @Test("nothing is cut when it all fits")
    func fits() {
        let workout = log.start(ShortWorkoutTests.upper, for: nil)
        #expect(log.shorten(workout, to: 90) == nil)
        #expect(workout.exercises.count == 5)
    }

    @Test("a superset left with one lift is that lift on its own, and Undo pairs them again")
    func supersets() throws {
        var day = ShortWorkoutTests.upper
        day.prescriptions[3].superset = "A"
        day.prescriptions[4].superset = "A"
        let workout = log.start(day, for: nil)
        let cut = try #require(log.shorten(workout, to: 30))
        #expect(workout.orderedExercises.count == 4)
        #expect(workout.orderedExercises.allSatisfy { $0.superset == nil })
        log.undo(cut)
        #expect(workout.orderedExercises.map(\.superset) == [nil, nil, nil, "A", "A"])
    }

    @Test("a workout done again in less time comes back whole the next time")
    func againIsWhole() throws {
        func finishAll(_ workout: Workout, at date: Date) {
            for set in workout.exercises.flatMap(\.orderedSets) {
                log.update(set, loadLb: 100, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
            _ = log.finish(workout, at: date)
        }
        let first = log.start(ShortWorkoutTests.upper, for: nil, at: .now.addingTimeInterval(-7 * 86_400))
        finishAll(first, at: .now.addingTimeInterval(-7 * 86_400))
        let short = try #require(
            log.again(first, for: nil, at: .now.addingTimeInterval(-86_400), size: .init(minutes: 20)))
        #expect(short.exercises.count < 5)
        finishAll(short, at: .now.addingTimeInterval(-86_400))
        let next = try #require(log.nextAgain(from: [short, first], for: nil))
        #expect(next.workoutID == first.id)
        #expect(next.day.prescriptions.count == 5)
        #expect(Calendar.current.isDate(next.last, inSameDayAs: short.startedAt))
    }
}
