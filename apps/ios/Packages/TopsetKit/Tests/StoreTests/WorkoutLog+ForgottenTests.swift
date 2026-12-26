import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("A workout nobody finished")
struct WorkoutLogForgottenTests {
    let container: ModelContainer
    let log: WorkoutLog
    private let day = ProgramDay(
        dayKey: "push-a", name: "Push A", weekday: .mon,
        prescriptions: [
            Prescription(
                slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8),
                target: .load(lb: 185), rpe: WireRange(min: 8, max: 8))
        ])

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A program's day started at noon, `days` days ago.
    private func started(daysAgo days: Double) -> Workout {
        let noon = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)
        let workout = log.start(day, for: nil)
        workout.programID = "prg_1"
        workout.startedAt = noon.addingTimeInterval(-days * 86_400)
        return workout
    }

    private var noon: Date { Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600) }

    @Test("one with nothing logged is gone the next day, so Today is today's")
    func empty() {
        _ = started(daysAgo: 1)
        #expect(log.workoutToResume(at: noon) == nil)
        #expect(log.activeWorkout() == nil)
    }

    @Test("the same day it opens again")
    func sameDay() {
        let workout = started(daysAgo: 0)
        #expect(log.workoutToResume(at: noon.addingTimeInterval(5 * 3600))?.id == workout.id)
    }

    @Test("one started before midnight is still on after it")
    func overMidnight() {
        let workout = started(daysAgo: 1)
        let midnight = Calendar.current.startOfDay(for: .now)
        workout.startedAt = midnight.addingTimeInterval(-600)
        #expect(log.workoutToResume(at: midnight.addingTimeInterval(600))?.id == workout.id)
    }

    @Test("a set in it, or a workout built by hand, is always kept")
    func kept() throws {
        let workout = started(daysAgo: 3)
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.log(set, via: .row, restSeconds: 0, at: workout.startedAt)
        #expect(log.workoutToResume(at: noon)?.id == workout.id)
        log.discard(workout)

        let own = log.start(at: noon.addingTimeInterval(-3 * 86_400))
        #expect(log.workoutToResume(at: noon)?.id == own.id)
    }

    @Test("finished the next day, it ends with its last set")
    func finishedLate() throws {
        let workout = started(daysAgo: 1)
        let last = workout.startedAt.addingTimeInterval(50 * 60)
        for set in try #require(workout.orderedExercises.first).orderedSets {
            log.log(set, via: .row, restSeconds: 0, at: last)
        }
        _ = try #require(log.finish(workout, at: noon))
        #expect(workout.endedAt == last)
    }

    @Test("finished a while after its last set, it ends at Finish")
    func finishedSoon() throws {
        let workout = started(daysAgo: 0)
        for set in try #require(workout.orderedExercises.first).orderedSets {
            log.log(set, via: .row, restSeconds: 0, at: workout.startedAt)
        }
        let finish = workout.startedAt.addingTimeInterval(3600)
        _ = try #require(log.finish(workout, at: finish))
        #expect(workout.endedAt == finish)
    }
}
