import Activities
import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Home

@MainActor
@Suite("Widget snapshot")
struct WidgetSnapshotBuilderTests {
    private func start(_ weekdays: [Weekday?], in context: ModelContext, on date: Date) -> Program {
        let days = weekdays.enumerated().map { index, weekday in
            ProgramDay(
                dayKey: "d\(index)", name: "Day \(index + 1)", weekday: weekday,
                prescriptions: [
                    Prescription(
                        slotKey: "d\(index).1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 4, max: 6),
                        target: .load(lb: 200), rpe: WireRange(min: 8, max: 8), restSeconds: 120)
                ])
        }
        return ProgramBook(context: context).start(
            ProgramSpec(name: "Block", goal: "strength", weeks: 8, deload: PlanDeload(weeks: [6]), days: days),
            startOn: date)
    }

    @Test("a program on any days still aims at its days a week")
    func anyDaysTarget() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        _ = start([nil, nil, nil], in: container.mainContext, on: .now)
        let snapshot = WidgetSnapshotBuilder.snapshot(in: container.mainContext, lifts: [])
        #expect(snapshot.week.target == 3)
    }

    @Test("Next workout shows the load the workout opens with, lighter in a deload week")
    func deloadLoad() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let fiveWeeksAgo = try #require(Calendar.current.date(byAdding: .day, value: -35, to: .now))
        _ = start([nil], in: container.mainContext, on: fiveWeeksAgo)
        let next = try #require(WidgetSnapshotBuilder.snapshot(in: container.mainContext, lifts: []).next)
        #expect(next.exercises.first?.load == loadLabel(180))
        #expect(next.week == "Week 6 of 8")
    }

    @Test("on any days a workout is due every day until it is done, and not again the day it was")
    func anyDaysAhead() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let program = start([nil, nil], in: context, on: .now)
        let (today, tomorrow) = (LocalDate.string(for: .now), Self.day(1))
        let before = WidgetSnapshotBuilder.snapshot(in: context, lifts: [])
        #expect(before.next?.name == "Day 1" && before.next?.localDate == today)
        #expect(before.session(on: tomorrow)?.name == "Day 1")

        let workout = Workout(name: "Day 1", startedAt: .now)
        workout.status = .completed
        workout.programID = program.id
        workout.dayKey = "d0"
        context.insert(workout)
        // Only a workout with a lift counts as the day's.
        WorkoutLog(context: context).add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        try context.save()
        let after = WidgetSnapshotBuilder.snapshot(in: context, lifts: [])
        #expect(after.next?.name == "Day 2" && after.next?.localDate == tomorrow)
        #expect(after.doneToday?.localDate == today)
    }

    @Test("a run fills today's circle but isn't one of the program's lifting days")
    func runOnly() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        _ = start([nil, nil], in: context, on: .now)
        let run = RunEntry(
            exerciseID: RunExercises.treadmillWalk, startedAt: .now, metres: 1_600, seconds: 900, detail: nil)
        #expect(WorkoutLog(context: context).logRun(run) != nil)
        let snapshot = WidgetSnapshotBuilder.snapshot(in: context, lifts: [])
        #expect(snapshot.week.trained.filter(\.self).count == 1)
        #expect(snapshot.week.done == 0 && snapshot.week.plates == [])
        #expect(snapshot.doneToday == nil)
    }

    @Test("a week after the program's last has no days left to do")
    func programOver() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let tenWeeksAgo = try #require(Calendar.current.date(byAdding: .day, value: -70, to: .now))
        _ = start([nil, nil, nil], in: container.mainContext, on: tenWeeksAgo)
        #expect(WidgetSnapshotBuilder.snapshot(in: container.mainContext, lifts: []).week.target == nil)
    }

    @Test("a program that starts later takes over from its first day")
    func handsOver() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        _ = start([nil], in: context, on: .now)
        let nextWeek = try #require(Calendar.current.date(byAdding: .day, value: 5, to: .now))
        _ = start([nil, nil], in: context, on: nextWeek)
        let snapshot = WidgetSnapshotBuilder.snapshot(in: context, lifts: [])
        #expect(snapshot.session(on: Self.day(4))?.week == "Week 1 of 8")
        #expect(snapshot.session(on: Self.day(4))?.localDate == Self.day(4))
        #expect(snapshot.week.target == 1)
        #expect(snapshot.session(on: Self.day(5))?.localDate == Self.day(5))
    }

    private static func day(_ ahead: Int) -> String {
        LocalDate.string(for: Calendar.current.date(byAdding: .day, value: ahead, to: .now) ?? .now)
    }

    @Test("the week's bar gets one plate a day, named after the day's last workout")
    func plates() {
        func workout(_ name: String, _ day: String, hour: Double) -> Workout {
            let workout = Workout(name: name, startedAt: Date(timeIntervalSince1970: 1_796_000_000 + hour * 3_600))
            workout.localDate = day
            return workout
        }
        let week = [
            workout("Squat", "2026-12-08", hour: 24), workout("Arms", "2026-12-07", hour: 5),
            workout("Bench", "2026-12-07", hour: 1),
        ]
        #expect(WidgetSnapshotBuilder.plates(week) == ["Arms", "Squat"])
    }
}
