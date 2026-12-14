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
            let entry = log.add(bench, to: workout, for: nil)
            entry.slotKey = "push-a.1"
            for set in entry.orderedSets {
                log.update(set, loadLb: 185, reps: 8)
                log.log(set, via: .row, restSeconds: 90, at: date)
            }
            _ = log.finish(workout, at: date)
            workout.programID = program.id
            workout.dayKey = "push-a"
        }
        // One untimed run first: the process's first SwiftData fetch of a model is a launch cost, which the
        // cold-launch budget covers, and on CI's shared simulator it alone took longer than the budget.
        _ = book.ramped(day, in: program, week: 21)
        let clock = ContinuousClock()
        // The median of nine: the slowest of a few measured the shared runner pausing the test, not the code.
        let times = (0..<9).map { _ in clock.measure { _ = book.ramped(day, in: program, week: 21) } }
        let median = times.sorted()[4]
        #expect(median < .milliseconds(limit), "program_week_ramp took \(median), budget \(limit) ms")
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

extension ProgramBookTests {
    @Test("diagnostic: where a ramping week's time goes")
    func rampPhases() throws {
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
            let entry = log.add(bench, to: workout, for: nil)
            entry.slotKey = "push-a.1"
            for set in entry.orderedSets {
                log.update(set, loadLb: 185, reps: 8)
                log.log(set, via: .row, restSeconds: 90, at: date)
            }
            _ = log.finish(workout, at: date)
            workout.programID = program.id
            workout.dayKey = "push-a"
        }
        let context = container.mainContext
        let clock = ContinuousClock()
        func median(_ work: () -> Void) -> String {
            work()
            let times = (0..<9).map { _ in clock.measure(work) }.sorted()
            let value = times[4].components
            return String(format: "%.2f", Double(value.attoseconds) / 1e15 + Double(value.seconds) * 1000)
        }
        let id: String? = program.id
        let until = Calendar.current.date(byAdding: .day, value: 140, to: start) ?? .now
        func fetch(_ properties: Bool) -> [Workout] {
            var descriptor = FetchDescriptor<Workout>(
                predicate: #Predicate { $0.programID == id && $0.startedAt >= start && $0.startedAt < until })
            if properties { descriptor.propertiesToFetch = [\.startedAt, \.slotsMet, \.slotsMissed] }
            return (try? context.fetch(descriptor)) ?? []
        }
        let calendar = try #require(ProgramCalendar(startedOn: program.startedOn, weeks: 26))
        let fetched = fetch(true)
        var report: [String] = ["fetched \(fetched.count)"]
        report.append("full \(median { _ = book.ramped(day, in: program, week: 21) })")
        report.append("current \(median { _ = program.current })")
        report.append("plan \(median { _ = program.current?.plan })")
        report.append(
            "catalog \(median { _ = plan.days.flatMap(\.prescriptions).map { Catalog.exercise($0.exerciseID) } })")
        report.append("fetchProps \(median { _ = fetch(true) })")
        report.append("fetchAll \(median { _ = fetch(false) })")
        report.append("weeks \(median { _ = fetched.map { calendar.week(of: $0.startedAt) } })")
        report.append("slots \(median { _ = fetched.map { ($0.slotsMet, $0.slotsMissed) } })")
        try context.save()
        report.append("savedFetch \(median { _ = fetch(true) })")
        report.append("savedFull \(median { _ = book.ramped(day, in: program, week: 21) })")
        #expect(Bool(false), "ramp phases ms: \(report.joined(separator: ", "))")
    }
}
