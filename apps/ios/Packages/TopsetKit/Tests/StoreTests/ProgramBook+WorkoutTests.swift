import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

/// Changes from the live workout that reach the program, and changes to
/// today that reach the live workout.
extension ProgramBookTests {
    /// Starts this week's Push A of the running program.
    func startPushA() throws -> (Program, Workout) {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        return (program, WorkoutLog(context: container.mainContext).start(day, for: nil))
    }

    @Test("a program day's workout knows its program, day and slots")
    func workoutKnowsItsDay() throws {
        let (program, workout) = try startPushA()
        #expect(workout.programID == program.id)
        #expect(workout.dayKey == "push-a")
        #expect(workout.orderedExercises.map(\.slotKey) == ["push-a.1", "push-a.2"])
        let plan = try #require(book.plan(of: workout))
        #expect(plan.week == 1)
        #expect(plan.slotKeys == ["push-a.1", "push-a.2"])
        #expect(plan.fromNowOn == "Weeks 1–8 · every Wednesday")
        #expect(plan.canRemoveSlot)
    }

    @Test("a workout without a program has no plan")
    func freestyleHasNoPlan() {
        let workout = WorkoutLog(context: container.mainContext).start()
        #expect(book.plan(of: workout) == nil)
    }

    @Test("a swap from now on saves the next version, and Undo puts the slot back")
    func swapFromNowOn() throws {
        let (program, workout) = try startPushA()
        let plan = try #require(book.plan(of: workout))
        let dumbbell = try #require(Catalog.exercise("dumbbell-bench-press"))
        let reps = book.prescription("push-a.2", in: plan)?.reps
        let change = ProgramBook.swap("push-a.2", to: dumbbell, reps: reps, startingLb: nil)
        let entry = try #require(book.saveFromNowOn([change], plan: plan))
        #expect(program.current?.number == 2)
        #expect(program.current?.plan.prescription("push-a.2")?.exerciseID == "dumbbell-bench-press")
        #expect(program.current?.plan.prescription("push-a.2")?.sets == 3)
        book.undo(entry)
        #expect(program.current?.plan.prescription("push-a.2")?.exerciseID == "incline-dumbbell-bench-press")
    }

    @Test("a change from now on that changes nothing saves nothing")
    func noChangeNoVersion() throws {
        let (program, workout) = try startPushA()
        let plan = try #require(book.plan(of: workout))
        let same = try #require(book.prescription("push-a.1", in: plan))
        #expect(book.saveFromNowOn([ProgramBook.update(same)], plan: plan) == nil)
        #expect(program.current?.number == 1)
    }

    @Test("swapping mid-workout moves the slot to the new lift")
    func swapMovesSlot() throws {
        let (_, workout) = try startPushA()
        let incline = try #require(workout.orderedExercises.last)
        let log = WorkoutLog(context: container.mainContext)
        let replacement = try #require(Catalog.exercise("dumbbell-bench-press"))
        let added = try #require(log.swap(incline, for: replacement, athlete: nil))
        #expect(added.slotKey == "push-a.2")
    }

    @Test("your AI's accepted change to today reaches the sets left, never the logged ones")
    func acceptedChangeReachesWorkout() throws {
        let (program, workout) = try startPushA()
        let bench = try #require(workout.orderedExercises.first)
        let first = try #require(bench.orderedSets.first)
        WorkoutLog(context: container.mainContext).log(first, via: .row, restSeconds: 0)
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a",
            changes: [.scaleLoad(slotKey: nil, pct: -10), .skipExercise(slotKey: "push-a.2")])
        try book.accept(try proposal(.sessionAdjustment(adjustment), programID: program.id))
        #expect(first.loadLb == 185)
        let left = bench.orderedSets.dropFirst().compactMap(\.loadLb)
        let allLighter = !left.isEmpty && left.allSatisfy { $0 < 185 }
        #expect(allLighter)
        #expect(workout.orderedExercises.map(\.exerciseID) == ["barbell-bench-press"])
    }

    @Test("your AI's lighter weight for today is one the lifter's own plates make")
    func acceptedChangeOwnPlates() throws {
        try ownPlates()
        let (program, workout) = try startPushA()
        let bench = try #require(workout.orderedExercises.first)
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a", changes: [.scaleLoad(slotKey: nil, pct: -10)])
        try book.accept(try proposal(.sessionAdjustment(adjustment), programID: program.id))
        #expect(bench.targetLoadLb == 170)
        #expect(bench.orderedSets.filter(\.type.isWork).allSatisfy { $0.loadLb == 170 })
    }

    @Test("This week only made while the day runs changes its sets left")
    func thisWeekReachesWorkout() throws {
        let (program, workout) = try startPushA()
        let day = try #require(program.current?.plan.days.first)
        book.changeThisWeek([.changeSets(slotKey: "push-a.1", delta: -1)], day: day, in: program)
        #expect(workout.orderedExercises.first?.orderedSets.count == 2)
    }

    @Test("a waiting change for today is found by its date and day")
    func waitingChangeMatchesDay() throws {
        let today = LocalDate.string(for: .now)
        let adjustment = SessionAdjustment(date: today, dayKey: "push-a", changes: [.skipDay])
        let draft = try proposal(.sessionAdjustment(adjustment))
        #expect(draft.adjusts(localDate: today, dayKey: "push-a"))
        #expect(!draft.adjusts(localDate: today, dayKey: "pull-a"))
        #expect(!draft.adjusts(localDate: "2020-01-01", dayKey: "push-a"))
    }
}
