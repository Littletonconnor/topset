import Contracts
import Foundation
import Store
import SwiftData
import Testing

extension ProgramBookTests {
    @Test("a ramping program climbs a point of RPE by the last week before its deload")
    func rampClimbs() throws {
        var plan = Self.plan
        plan.ramp = true
        let program = book.start(plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        #expect(book.ramped(day, in: program, week: 1).prescriptions.map(\.rpe) == day.prescriptions.map(\.rpe))
        let fifth = book.ramped(day, in: program, week: 5).prescriptions
        #expect(fifth.map(\.rpe) == [WireRange(min: 9, max: 9), WireRange(min: 9, max: 9)])
        #expect(fifth.map(\.sets) == [3, 3])
        #expect(book.ramped(day, in: program, week: 6).prescriptions.map(\.rpe) == day.prescriptions.map(\.rpe))
    }

    @Test("a program that doesn't ramp runs as written every week")
    func noRamp() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        #expect(book.ramped(day, in: program, week: 5) == day)
    }

    @Test("a lift whose weeks are written out runs them, and a ramp moves only the others")
    func writtenWeeks() throws {
        var plan = Self.plan
        plan.ramp = true
        plan.days[0].prescriptions[0].byWeek = [WeekDose(week: 5, sets: 5, rpe: WireRange(min: 8, max: 8))]
        let program = book.start(plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let fifth = book.ramped(day, in: program, week: 5).prescriptions
        #expect(fifth[0].sets == 5)
        #expect(fifth[0].rpe == WireRange(min: 8, max: 8))
        #expect(fifth[1].rpe == WireRange(min: 9, max: 9))
        #expect(book.ramped(day, in: program, week: 4).prescriptions[0].sets == day.prescriptions[0].sets)
    }

    @Test("a ramp grows from met slots, and workouts kept before slots were judged give the same plan")
    func rampFromLegacyWorkouts() throws {
        var plan = Self.plan
        plan.ramp = true
        let start = Calendar.current.date(byAdding: .day, value: -28, to: Self.thisMonday) ?? .now
        let program = book.start(plan, startOn: start)
        let day = try #require(program.current?.plan.days.first)
        let log = WorkoutLog(context: container.mainContext)
        var workouts: [Workout] = []
        for week in 0..<4 {
            let date = Calendar.current.date(byAdding: .day, value: week * 7 + 2, to: start) ?? .now
            let workout = log.start(name: "Push A", at: date)
            for slot in day.prescriptions {
                let entry = log.add(try #require(Catalog.exercise(slot.exerciseID)), to: workout, for: nil)
                entry.slotKey = slot.slotKey
                for set in entry.orderedSets {
                    log.update(set, loadLb: 135, reps: 15)
                    log.log(set, via: .row, restSeconds: 90, at: date)
                }
            }
            _ = log.finish(workout, at: date)
            workout.programID = program.id
            workout.dayKey = day.dayKey
            workouts.append(workout)
        }
        let judged = book.ramped(day, in: program, week: 5).prescriptions.map(\.sets)
        #expect(judged.reduce(0, +) > day.prescriptions.map(\.sets).reduce(0, +))
        for workout in workouts {
            workout.slotsMet = nil
            workout.slotsMissed = nil
        }
        #expect(book.ramped(day, in: program, week: 5).prescriptions.map(\.sets) == judged)
    }

    @Test("working out a ramping week stays inside a tap with 20 weeks of logged workouts")
    func rampBudget() throws {
        let limit = try Self.budget("program_week_ramp")
        var plan = Self.plan
        plan.ramp = true
        plan.weeks = 26
        plan.deload = nil
        let start = Calendar.current.date(byAdding: .day, value: -140, to: Self.thisMonday) ?? .now
        let program = book.start(plan, startOn: start)
        let day = try #require(program.current?.plan.days.first)
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let log = WorkoutLog(context: container.mainContext)
        for session in 0..<60 {
            let date =
                Calendar.current.date(byAdding: .day, value: session / 3 * 7 + session % 3 * 2, to: start) ?? .now
            let workout = log.start(name: "Push A", at: date)
            // Set before the workout finishes and saves, as starting a program day does: set after, they stay
            // unsaved, and every fetch then checks those workouts in memory as well as the store.
            workout.programID = program.id
            workout.dayKey = "push-a"
            let entry = log.add(bench, to: workout, for: nil)
            entry.slotKey = "push-a.1"
            for set in entry.orderedSets {
                log.update(set, loadLb: 185, reps: 8)
                log.log(set, via: .row, restSeconds: 90, at: date)
            }
            _ = log.finish(workout, at: date)
        }
        // One untimed run first: the process's first SwiftData fetch of a model is a launch cost, which the
        // cold-launch budget covers, and on CI's shared simulator it alone took longer than the budget.
        _ = book.ramped(day, in: program, week: 21)
        let clock = ContinuousClock()
        // The fastest of fifteen: the code's own cost is the floor, and the shared runner pausing the test or
        // running other tests beside it only adds to a run. A slower `ramped` slows every run, the fastest too.
        let times = (0..<15).map { _ in clock.measure { _ = book.ramped(day, in: program, week: 21) } }
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "program_week_ramp took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ProgramBook+RampTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
