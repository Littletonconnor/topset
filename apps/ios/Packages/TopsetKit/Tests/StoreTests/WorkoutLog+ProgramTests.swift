import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Starting a program day")
struct WorkoutLogProgramTests {
    @Test("each exercise starts with the day's sets, reps and load")
    func startsDay() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let day = ProgramDay(
            dayKey: "push-a", name: "Push A", weekday: .wed,
            prescriptions: [
                Prescription(
                    slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 4, reps: WireRange(min: 6, max: 8),
                    target: .load(lb: 185), rpe: WireRange(min: 8, max: 8))
            ])
        let workout = log.start(day, for: nil)
        #expect(workout.name == "Push A")
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.orderedSets.count == 4)
        #expect(bench.targetLoadLb == 185)
        #expect(bench.repRange == Bounds(min: 6, max: 8))
        #expect(bench.orderedSets.first?.loadLb == 185)
    }

    @Test("after 10 weeks away the first load back is lighter, and says why")
    func afterLayoff() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let away = Date.now.addingTimeInterval(-70 * 86_400)
        let earlier = log.start(at: away)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: earlier, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 185, reps: 8)
            log.log(set, via: .row, restSeconds: 0, at: away)
        }
        _ = log.finish(earlier, at: away)
        let day = ProgramDay(
            dayKey: "push-a", name: "Push A", weekday: .wed,
            prescriptions: [
                Prescription(
                    slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8),
                    target: .load(lb: 185), rpe: WireRange(min: 8, max: 8))
            ])
        let bench = try #require(log.start(day, for: nil).orderedExercises.first)
        #expect((bench.targetLoadLb ?? 0) < 185)
        #expect(bench.targetReason?.hasPrefix("10 weeks since last time. Starting at ") == true)
    }

    @Test("starting a day before the program's first day starts the program today")
    func startsEarly() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let later = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let program = book.start(ProgramBookTests.plan, startOn: later)
        let day = try #require(program.current?.plan.days.first)
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        #expect(program.startedOn == LocalDate.string(for: .now))
        #expect(book.plan(of: workout)?.week == 1)
    }

    @Test("this week's changes to the day apply when it starts")
    func appliesThisWeek() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        book.changeThisWeek(
            [.skipExercise(slotKey: "push-a.2"), .changeSets(slotKey: "push-a.1", delta: -1)], day: day, in: program)
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        #expect(workout.orderedExercises.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(workout.orderedExercises.first?.orderedSets.count == 2)
    }

    @Test("a superset in the plan starts as one, resting after the round as long as its last lift")
    func startsSuperset() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let reps = WireRange(min: 10, max: 12)
        let day = ProgramDay(
            dayKey: "legs", name: "Legs", weekday: .wed,
            prescriptions: [
                Prescription(
                    slotKey: "legs.1", exerciseID: "leg-press", sets: 3, reps: reps, target: .rpe, restSeconds: 30,
                    superset: "A"),
                Prescription(
                    slotKey: "legs.2", exerciseID: "lying-leg-curl", sets: 3, reps: reps, target: .rpe,
                    restSeconds: 90, superset: "A"),
            ])
        let workout = log.start(day, for: nil)
        #expect(workout.blocks.count == 1)
        #expect(workout.orderedExercises.map(\.superset) == ["A", "A"])
        #expect(workout.orderedExercises.map(\.supersetRestSeconds) == [90, 90])
    }
}
