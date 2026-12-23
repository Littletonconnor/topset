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
