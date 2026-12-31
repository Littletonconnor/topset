import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    /// The day opens at the loads a workout started now fills in.
    private func expectSameAsWorkout(_ opened: OpeningDay, _ day: ProgramDay) {
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        #expect(opened.isDeload == workout.deload)
        #expect(opened.day.prescriptions.map(\.exerciseID) == workout.orderedExercises.map(\.exerciseID))
        #expect(opened.day.prescriptions.map(\.target.loadLb) == workout.orderedExercises.map(\.targetLoadLb))
        #expect(opened.day.prescriptions.map(\.sets) == workout.orderedExercises.map(\.orderedSets.count))
    }

    func nextLoad(_ loadLb: Double, for exerciseID: String, at date: Date = .now) {
        let stats = ExerciseStats(exerciseID: exerciseID, name: "", performedAt: date)
        stats.nextLoadLb = loadLb
        container.mainContext.insert(stats)
    }

    @Test("a day opens at the next load the lifter earned, as its workout does")
    func opensAtNextLoad() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        nextLoad(200, for: "barbell-bench-press")
        let opened = book.opening(day, in: program)
        #expect(opened.day.prescriptions.map(\.target) == [.load(lb: 200), .load(lb: 65)])
        #expect(opened.planned == nil)
        #expect(opened.firstTime.isEmpty)
        expectSameAsWorkout(opened, day)
    }

    @Test("in a deload week the day opens lighter from the earned load, a set shorter, as its workout does")
    func opensInDeload() throws {
        let start = try #require(Calendar.current.date(byAdding: .day, value: -35, to: Self.thisMonday))
        let program = book.start(Self.plan, startOn: start)
        let day = try #require(program.current?.plan.days.first)
        // Trained last week: two weeks without a workout would be a break, which starts easy instead.
        let last = Workout(name: day.name, startedAt: .now.addingTimeInterval(-7 * 86_400))
        last.programID = program.id
        last.dayKey = day.dayKey
        last.status = .completed
        container.mainContext.insert(last)
        nextLoad(200, for: "barbell-bench-press")
        let opened = book.opening(day, in: program)
        #expect(opened.isDeload)
        #expect(opened.planned?.weeks == [6])
        #expect(opened.day.prescriptions.first?.target == .load(lb: 180))
        #expect(opened.day.prescriptions.map(\.sets) == [2, 2])
        expectSameAsWorkout(opened, day)
    }

    @Test("a lift swapped in for the week opens at its own next load, or its effort when it has none")
    func opensSwapped() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        nextLoad(70, for: "dumbbell-bench-press")
        book.changeThisWeek(
            [
                .swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press"),
                .swapExercise(slotKey: "push-a.2", exerciseID: "landmine-press"),
            ], day: day, in: program)
        let opened = book.opening(day, in: program)
        #expect(opened.day.prescriptions.map(\.target) == [.load(lb: 70), .rpe])
        #expect(opened.firstTime == ["push-a.2"])
        expectSameAsWorkout(opened, day)
    }

    @Test("after weeks away the day opens as light as its workout")
    func opensAfterLayoff() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        nextLoad(200, for: "barbell-bench-press", at: .now.addingTimeInterval(-70 * 86_400))
        let opened = book.opening(day, in: program)
        #expect((opened.day.prescriptions.first?.target.loadLb ?? 200) < 200)
        expectSameAsWorkout(opened, day)
    }
}
