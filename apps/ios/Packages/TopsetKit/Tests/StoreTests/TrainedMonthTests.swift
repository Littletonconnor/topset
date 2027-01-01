import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@Suite("A trained month")
struct TrainedMonthTests {
    private func day(_ date: String, _ load: Double, lift: String = "back-squat") -> TrainingRecap.Day {
        .init(exerciseID: lift, localDate: date, sets: [SetInput(type: .working, loadLb: load, reps: 5, rpe: 8)])
    }

    @Test("each day names the lifts with a new best on it, and a lift's first day is none")
    func bests() {
        let days = [
            day("2026-11-20", 200), day("2026-12-03", 210), day("2026-12-10", 205), day("2026-12-17", 215),
            day("2026-12-03", 100, lift: "barbell-bench-press"), day("2026-12-17", 105, lift: "barbell-bench-press"),
        ]
        #expect(
            TrainingRecap.bestsByDay(days, from: "2026-12-01") == [
                "2026-12-03": ["back-squat"], "2026-12-17": ["back-squat", "barbell-bench-press"],
            ])
    }

    @Test("a workout's line is its heaviest set with the most reps, or the time of a hold")
    func top() {
        let sets = [(225.0, 6), (230, 5), (230, 6)].map { SetInput(type: .working, loadLb: $0.0, reps: $0.1, rpe: 8) }
        #expect(WorkoutShare.top("barbell-bench-press", of: sets) == "230 × 6")
        #expect(WorkoutShare.top("barbell-bench-press", of: []) == nil)
    }

    @Test("a workout named after its one lift doesn't say the name twice")
    func line() {
        #expect(TrainedMonth.line(lift: "Back Squat", top: "255 × 6", workout: "Lower") == "Back Squat 255 × 6")
        #expect(TrainedMonth.line(lift: "Walk", top: "1.6 mi in 30:00", workout: "Walk") == "1.6 mi in 30:00")
        #expect(TrainedMonth.line(lift: "Walk", top: nil, workout: "Walk") == "Walk")
        #expect(TrainedMonth.line(lift: nil, top: nil, workout: "Lower").isEmpty)
    }
}

@MainActor
@Suite("Reading a month of workouts")
struct TrainedMonthReadTests {
    @Test("each workout says its lead lift, and the month the first four weeks ended keeps them")
    func seeded() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        DemoSeed.apply(DemoSeed.Scenario.firstMonth.rawValue, to: context)
        let span = try #require(FirstMonth.span(in: context))
        let last = try #require(LocalDate.date(from: span.through))
        let whole = try #require(Calendar.iso.dateInterval(of: .month, for: last))

        let month = TrainedMonth.build(context, in: whole)
        let workouts = try context.fetch(WorkoutQuery.completed(in: whole))
        #expect(month.rows.map(\.id) == workouts.map(\.id))
        #expect(month.rows.allSatisfy { !$0.lead.isEmpty })
        #expect(month.hasFirstMonth == span.hasOpened(on: LocalDate.string(for: .now)))

        let before = DateInterval(start: whole.start.addingTimeInterval(-400 * 86_400), duration: 86_400)
        #expect(TrainedMonth.build(context, in: before) == TrainedMonth())
    }

    @Test("a December keeps its year's recap once another month was trained")
    func year() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let december = Calendar.iso.date(from: DateComponents(year: 2025, month: 12, day: 10)) ?? .now
        func train(on date: Date) {
            let workout = Workout(name: "Upper", startedAt: date)
            workout.status = .completed
            context.insert(workout)
        }
        train(on: december)
        let whole = try #require(Calendar.iso.dateInterval(of: .month, for: december))
        #expect(!TrainedMonth.build(context, in: whole).hasYear)
        train(on: december.addingTimeInterval(-60 * 86_400))
        #expect(TrainedMonth.build(context, in: whole).hasYear)
    }
}
