import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Lifts added outside the program and not begun, kept with the account")
struct UnstartedLiftsTests {
    /// One phone: its database and what it saves beside it.
    @MainActor
    private struct Phone {
        let container: ModelContainer
        let defaults: UserDefaults
        var log: WorkoutLog { WorkoutLog(context: container.mainContext, defaults: defaults) }

        init() throws {
            container = try TopsetStore.makeContainer(inMemory: true)
            defaults = try #require(UserDefaults(suiteName: "unstarted-\(UUID().uuidString)"))
        }

        /// The workout and the kept values as this phone would send them, brought back on `other`.
        func moves(_ workout: Workout, to other: Phone) throws -> Workout {
            let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
            let context = other.container.mainContext
            let back = Workout.restore(record, as: .inProgress, in: context)
            try context.save()
            KeptValues(other.defaults).take(KeptValues(defaults).changes())
            other.log.planBack(back.id, for: nil)
            return back
        }
    }

    private func add(_ id: String, to workout: Workout, on phone: Phone) throws -> WorkoutExercise {
        phone.log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
    }

    private func key(_ workout: Workout) -> String { UnstartedLifts.key(workout.id) }

    @Test("signing in on another phone finds each lift in its place, with its sets and note")
    func comesBack() throws {
        let old = try Phone()
        let workout = old.log.start()
        let row = try add("barbell-row", to: workout, on: old)
        let bench = try add("barbell-bench-press", to: workout, on: old)
        let plank = try add("plank", to: workout, on: old)
        for set in row.orderedSets { old.log.update(set, loadLb: 135, reps: 9) }
        old.log.saveNote("Straps", on: row)
        for set in bench.orderedSets { old.log.update(set, loadLb: 185, reps: 5) }
        old.log.log(try #require(bench.orderedSets.first), via: .row, restSeconds: 0)

        let new = try Phone()
        let back = try old.moves(workout, to: new)
        #expect(back.orderedExercises.map(\.id) == [row.id, bench.id, plank.id])
        let backRow = try #require(back.orderedExercises.first)
        #expect(backRow.orderedSets.map(\.loadLb) == row.orderedSets.map(\.loadLb))
        #expect(backRow.orderedSets.map(\.reps) == row.orderedSets.map(\.reps))
        #expect(backRow.note == "Straps")
        #expect(backRow.planText == row.planText)
        #expect(back.orderedExercises.last?.measure == plank.measure)
        #expect(back.orderedExercises.last?.orderedSets.map(\.durationS) == plank.orderedSets.map(\.durationS))
        #expect(back.exercises.flatMap(\.sets).count(where: \.isLogged) == 1)
        // A second time adds nothing.
        new.log.planBack(back.id, for: nil)
        #expect(back.exercises.count == 3)
    }

    @Test("a lift begun or taken out is no longer kept, and a finished workout keeps none")
    func forgets() throws {
        let phone = try Phone()
        let workout = phone.log.start()
        let row = try add("barbell-row", to: workout, on: phone)
        let bench = try add("barbell-bench-press", to: workout, on: phone)
        #expect(UnstartedLifts.read(workout.id, from: phone.defaults)?.lifts.count == 2)
        phone.log.update(try #require(row.orderedSets.first), loadLb: 135, reps: 8)
        phone.log.log(try #require(row.orderedSets.first), via: .row, restSeconds: 0)
        #expect(UnstartedLifts.read(workout.id, from: phone.defaults)?.lifts.map(\.id) == [bench.id])
        phone.log.remove(bench)
        #expect(phone.defaults.object(forKey: key(workout)) == nil)
        _ = try add("plank", to: workout, on: phone)
        #expect(phone.defaults.object(forKey: key(workout)) != nil)
        phone.log.finish(workout)
        #expect(phone.defaults.object(forKey: key(workout)) == nil)
    }

    @Test("a workout thrown away keeps nothing")
    func discarded() throws {
        let phone = try Phone()
        let workout = phone.log.start()
        _ = try add("plank", to: workout, on: phone)
        let key = key(workout)
        phone.log.discard(workout)
        #expect(phone.defaults.object(forKey: key) == nil)
    }

    @Test("a set logged before the plan is back leaves what is kept alone")
    func waitsForThePlan() throws {
        let phone = try Phone()
        let workout = phone.log.start()
        let bench = try add("barbell-bench-press", to: workout, on: phone)
        _ = try add("plank", to: workout, on: phone)
        phone.defaults.set(workout.id, forKey: SyncService.runningKey)
        phone.log.update(try #require(bench.orderedSets.first), loadLb: 185, reps: 5)
        phone.log.log(try #require(bench.orderedSets.first), via: .row, restSeconds: 0)
        #expect(UnstartedLifts.read(workout.id, from: phone.defaults)?.lifts.count == 2)
    }

    @Test("a program's own lifts are planned again, never kept")
    func programLifts() throws {
        let phone = try Phone()
        let book = ProgramBook(context: phone.container.mainContext, defaults: phone.defaults)
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let workout = phone.log.start(try #require(program.current?.plan.days.first), for: nil)
        #expect(phone.defaults.object(forKey: key(workout)) == nil)
        let plank = try add("plank", to: workout, on: phone)
        #expect(UnstartedLifts.read(workout.id, from: phone.defaults)?.lifts.map(\.id) == [plank.id])
    }
}
