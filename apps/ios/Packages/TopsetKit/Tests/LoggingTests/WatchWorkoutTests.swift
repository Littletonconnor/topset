import Foundation
import Store
import SwiftData
import Testing
import Training
import WatchSync

@testable import Logging

@MainActor
@Suite("A workout logged from the Watch")
struct WatchWorkoutTests {
    let container: ModelContainer
    let log: WorkoutLog
    /// The Watch and the phone agree on the time; a little in the past, so what it did is behind the phone.
    let now = Date.now.addingTimeInterval(-120)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Bench with three sets at 185 × 8 and a 3:00 rest, then a row.
    private func workout() throws -> Workout {
        let workout = log.start(name: "Upper A", at: now.addingTimeInterval(-600))
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        bench.restSeconds = 180
        for set in bench.orderedSets.dropFirst(3) { log.delete(set) }
        for set in bench.orderedSets { log.update(set, loadLb: 185, reps: 8) }
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        for set in row.orderedSets { log.update(set, loadLb: 135, reps: 10) }
        return workout
    }

    /// The Watch's own log, given the workout as it stands.
    private func watch(_ workout: Workout) -> WristLog {
        var wrist = WristLog(watch: "w")
        take(workout, in: &wrist)
        return wrist
    }

    private func take(_ workout: Workout, received: Int = 0, in wrist: inout WristLog) {
        var state = PhoneState(
            sentAt: .now, received: ["w": received], unit: .pounds, countsRepsLeft: false,
            gym: WeightUnit.pounds.standardGym)
        state.workout = WatchWorkout.copy(of: workout, athlete: nil)
        wrist.take(state)
    }

    private func logNext(_ wrist: inout WristLog, at date: Date) throws {
        let row = try #require(wrist.workout?.next)
        let done = wrist.log(row, figure: row.figure, now: date)
        #expect(done)
    }

    @Test("a set logged there is logged here, when it was done, with the same rest")
    func logs() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now)
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        #expect(set.completedAt == now)
        #expect(set.via == .watch)
        #expect(workout.restEndsAt == now.addingTimeInterval(180))
        #expect(wrist.workout?.restEndsAt == workout.restEndsAt)
        #expect(wrist.workout?.next?.id == WorkoutProgress(workout).current?.id)
    }

    @Test("a lift on its own kind of bar takes that bar to the Watch; the rest use the gym's")
    func bars() throws {
        let workout = try workout()
        log.add(try #require(Catalog.exercise("ez-bar-curl")), to: workout, for: nil)
        let copy = WatchWorkout.copy(of: workout, athlete: nil)
        #expect(copy.lifts.map(\.gym?.barLb) == [nil, nil, 25])
    }

    @Test("the same commands twice log each set once")
    func twice() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        wrist.addSet(to: try #require(workout.orderedExercises.first?.id), now: now)
        for _ in 0..<2 { _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now) }
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.sets.count(where: \.isLogged) == 1)
        #expect(bench.sets.count == 4)
        #expect(bench.orderedSets.first?.editCount == 0)
    }

    @Test("a whole workout done out of reach lands in one go, and reads the same on both")
    func offline() throws {
        let workout = try workout()
        var wrist = watch(workout)
        for minute in 0..<3 { try logNext(&wrist, at: now.addingTimeInterval(Double(minute) * 30)) }
        wrist.rate(try #require(wrist.workout?.lastLogged), rpe: 9, now: now.addingTimeInterval(70))
        _ = WatchWorkout.apply(
            wrist.batch.commands, in: container.mainContext, now: now.addingTimeInterval(100))
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.sets.allSatisfy { $0.isLogged })
        #expect(bench.orderedSets.last?.rpe == 9)
        let last = wrist.batch.commands.last?.number ?? 0
        let before = wrist.workout
        take(workout, received: last, in: &wrist)
        #expect(wrist.pending.isEmpty)
        #expect(wrist.workout?.next?.id == before?.next?.id)
    }

    @Test("a set changed on the phone since is left alone")
    func phoneWins() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.log(set, via: .row, restSeconds: 0)
        log.update(set, loadLb: 195, reps: 8)
        _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now)
        #expect(set.loadLb == 195)
        #expect(set.via == .row)
    }

    @Test("a set done there after its row went from the phone is still kept")
    func rowGone() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        let bench = try #require(workout.orderedExercises.first)
        log.delete(try #require(bench.orderedSets.first))
        _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now)
        #expect(bench.sets.count(where: \.isLogged) == 1)
        #expect(bench.sets.count == 3)
    }

    @Test("undoing there takes the set back here")
    func undoes() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        wrist.undoLast(now: now.addingTimeInterval(5))
        _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now)
        #expect(workout.orderedExercises.first?.sets.contains { $0.isLogged } == false)
        #expect(workout.restEndsAt == nil)
    }

    @Test("finishing there finishes here; with no working set the workout goes")
    func finishes() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now)
        let result = WatchWorkout.finish(workout.id, at: now, in: container.mainContext)
        #expect(result?.workoutID == workout.id)
        #expect(workout.endedAt == now)
        #expect(log.activeWorkout() == nil)
        let empty = try self.workout()
        #expect(WatchWorkout.finish(empty.id, at: now, in: container.mainContext) == nil)
        #expect(log.activeWorkout() == nil)
    }

    @Test("a superset rests after the round, not inside it")
    func superset() throws {
        let workout = try workout()
        log.arrangeSuperset(workout.orderedExercises, restSeconds: 90)
        let copy = WatchWorkout.copy(of: workout, athlete: nil)
        #expect(copy.blocks.count == 1)
        #expect(copy.blocks.first?.prefix(4).map(\.restSeconds) == [0, 90, 0, 90])
        #expect(copy.lifts.map(\.place) == ["A", "B"])
    }
}

extension WatchWorkoutTests {
    @Test("a superset with no rest of its own rests by the setting, on the phone and the Watch")
    func supersetBySetting() throws {
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: .new)
        let preferences = Preferences()
        preferences.restAccessorySeconds = 45
        athlete.preferences = preferences
        let running = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: running, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: running, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: nil)
        let copy = WatchWorkout.copy(of: running, athlete: athlete)
        #expect(copy.blocks.first?.prefix(2).map(\.restSeconds) == [0, 45])
        log.log(try #require(press.orderedSets.first), via: .row, restSeconds: 0)
        #expect(RestPolicy.seconds(after: try #require(curl.orderedSets.first), athlete: athlete) == 45)
    }
}

/// Lifts the phone took away while the Watch was out of reach.
extension WatchWorkoutTests {
    @Test("a set done on a lift the phone swapped away meanwhile is kept, under the lift it was done on")
    func swappedAway() throws {
        let workout = try workout()
        let bench = try #require(workout.orderedExercises.first)
        let benchID = bench.id
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        let dumbbells = try #require(Catalog.exercise("dumbbell-bench-press"))
        let added = try #require(log.swap(bench, for: dumbbells, athlete: nil))
        for _ in 0..<2 { _ = WatchWorkout.apply(wrist.batch.commands, in: container.mainContext, now: now) }
        #expect(workout.exercises.count == 3)
        let back = try #require(workout.exercises.first { $0.id == benchID })
        #expect(back.exerciseID == "barbell-bench-press")
        #expect(back.orderedSets.map(\.loadLb) == [185])
        #expect(back.orderedSets.map(\.reps) == [8])
        #expect(back.orderedSets.first?.completedAt == now)
        #expect(added.sets.allSatisfy { !$0.isLogged })
        #expect(workout.orderedExercises.map(\.position) == [1, 2, 3])
    }

    @Test("a set taken back on the Watch never brings a lift back")
    func undoneOnTheWatch() throws {
        let workout = try workout()
        var wrist = watch(workout)
        try logNext(&wrist, at: now)
        wrist.undoLast(now: now)
        let last = try #require(wrist.batch.commands.last)
        log.remove(try #require(workout.orderedExercises.first))
        _ = WatchWorkout.apply([last], in: container.mainContext, now: now)
        #expect(workout.exercises.count == 1)
    }
}
