import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The rest of a running workout's plan, after a sign-in brought it back")
struct WorkoutLogPlanBackTests {
    let container: ModelContainer
    var log: WorkoutLog { WorkoutLog(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    /// Two lifts a day, three sets each.
    private static let plan = ProgramSpec(
        name: "Upper", goal: "muscle", weeks: 8,
        days: [
            ProgramDay(
                dayKey: "push-a", name: "Push A", weekday: nil,
                prescriptions: [
                    slot("push-a.1", "barbell-bench-press", load: 185),
                    slot("push-a.2", "incline-dumbbell-bench-press", load: 65),
                ])
        ])

    private static func slot(_ key: String, _ exercise: String, load: Double) -> Prescription {
        Prescription(
            slotKey: key, exerciseID: exercise, sets: 3, reps: WireRange(min: 6, max: 8), target: .load(lb: load),
            rpe: WireRange(min: 8, max: 8), restSeconds: 150)
    }

    /// The workout as the account holds it, taken off this phone and brought back as a sign-in does.
    private func signInAgain(_ workout: Workout, program: Program?) throws -> Workout {
        let context = container.mainContext
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID(), program: program))
        context.delete(workout)
        try context.save()
        let back = Workout.restore(record, as: .inProgress, in: context)
        try context.save()
        return back
    }

    private func startDay() throws -> (workout: Workout, program: Program) {
        let program = ProgramBook(context: container.mainContext).start(Self.plan, startOn: ProgramBookTests.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        return (log.start(day, for: nil), program)
    }

    @Test("a program day has its sets left and the lifts not begun, in the day's order")
    func programDay() throws {
        let (workout, program) = try startDay()
        let first = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)
        let back = try signInAgain(workout, program: program)
        #expect(back.orderedExercises.map(\.orderedSets.count) == [1])

        log.planBack(back.id, for: nil)
        let lifts = back.orderedExercises
        #expect(lifts.map(\.exerciseID) == ["barbell-bench-press", "incline-dumbbell-bench-press"])
        #expect(lifts.map(\.orderedSets.count) == [3, 3])
        #expect(lifts.flatMap(\.orderedSets).count(where: \.isLogged) == 1)
        #expect(lifts.first?.orderedSets.map(\.loadLb) == [185, 185, 185])
        #expect(lifts.last?.orderedSets.first?.loadLb == 65)
        #expect(lifts.map(\.restSeconds) == [150, 150])
    }

    @Test("a lift done out of order keeps its place after the ones before it in the day")
    func outOfOrder() throws {
        let (workout, program) = try startDay()
        let second = try #require(workout.orderedExercises.last?.orderedSets.first)
        log.log(second, via: .row, restSeconds: 0)
        let back = try signInAgain(workout, program: program)
        log.planBack(back.id, for: nil)
        #expect(back.orderedExercises.map(\.slotKey) == ["push-a.1", "push-a.2"])
        #expect(back.orderedExercises.map(\.position) == [1, 2])
    }

    @Test("a workout without a program gets the sets left on the lifts begun, and running it twice adds nothing")
    func freestyle() throws {
        let workout = log.start()
        let lift = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let planned = lift.orderedSets.count
        let first = try #require(lift.orderedSets.first)
        log.update(first, loadLb: 135, reps: 8)
        log.log(first, via: .row, restSeconds: 0)
        let back = try signInAgain(workout, program: nil)
        log.planBack(back.id, for: nil)
        log.planBack(back.id, for: nil)
        #expect(back.orderedExercises.map(\.orderedSets.count) == [planned])
        #expect(back.orderedExercises.first?.orderedSets.last?.loadLb == 135)
    }

    @Test("a finished workout is left as it was done")
    func finished() throws {
        let (workout, program) = try startDay()
        let first = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)
        let back = try signInAgain(workout, program: program)
        back.status = .completed
        log.planBack(back.id, for: nil)
        #expect(back.orderedExercises.map(\.orderedSets.count) == [1])
    }
}
