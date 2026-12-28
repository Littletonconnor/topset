import Foundation
import HistoryFiles
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log")
struct WorkoutLogTests {
    let container: ModelContainer
    let log: WorkoutLog
    let bench: CatalogExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        bench = try #require(Catalog.exercise("barbell-bench-press"))
    }

    @Test("there is only ever one workout running")
    func oneWorkout() {
        let first = log.start()
        let second = log.start()
        #expect(first.id == second.id)
        #expect(log.activeWorkout()?.id == first.id)
    }

    @Test("a new exercise gets three planned sets in the goal's range")
    func plannedSets() {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        #expect(entry.orderedSets.count == 3)
        #expect(entry.orderedSets.allSatisfy { !$0.isLogged && $0.type == .working })
        #expect(entry.repRange == Bounds(min: 8, max: 12))
    }

    @Test("a deleted set comes back with Undo exactly as it was")
    func deleteAndRestore() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.dropFirst().first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .row, restSeconds: 0)
        log.rate(set, rpe: 8)
        let id = set.id
        let position = set.position
        let deleted = try #require(log.delete(set))
        #expect(entry.orderedSets.count == 2)
        log.restore(deleted)
        let back = try #require(entry.orderedSets.first { $0.id == id })
        #expect(entry.orderedSets.count == 3)
        #expect(back.position == position)
        #expect(back.loadLb == 185 && back.reps == 8 && back.rpe == 8 && back.isLogged)
        log.restore(deleted)
        #expect(entry.orderedSets.count == 3)
    }

    @Test("logging a set saves it and starts the rest timer")
    func logSet() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .dock, restSeconds: 150, at: Date(timeIntervalSince1970: 1000))
        #expect(set.isLogged)
        #expect(set.editCount == 0)
        #expect(workout.restEndsAt == Date(timeIntervalSince1970: 1150))
    }

    @Test("finishing drops unlogged rows and plans next time")
    func finish() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 185, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        log.addSet(to: entry)
        let result = try #require(log.finish(workout))
        #expect(workout.status == .completed)
        #expect(entry.sets.filter(\.isLogged).count == 3)
        #expect(result.figures.workingSets == 3)
        #expect(result.nextTimes.first?.loadLb == 190)
        #expect(result.nextTimes.first?.because == "Hit 12, 12, 12. Adding 5 lb.")
    }

    @Test("the next workout starts from the new target")
    func nextWorkout() throws {
        let first = log.start()
        let entry = log.add(bench, to: first, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 185, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        _ = log.finish(first)
        let second = log.start()
        let again = log.add(bench, to: second, for: nil)
        #expect(again.targetLoadLb == 190)
        #expect(again.orderedSets.allSatisfy { $0.loadLb == 190 && $0.reps == 8 })
        #expect(again.lastTime == "185 × 12, 12, 12")
    }

    @Test("finishing with nothing logged discards the workout")
    func emptyFinish() {
        let workout = log.start()
        log.add(bench, to: workout, for: nil)
        #expect(log.finish(workout) == nil)
        #expect(log.activeWorkout() == nil)
    }

    @Test("finishing with only warm-ups logged discards the workout")
    func warmUpOnlyFinish() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        log.addSet(to: entry, warmup: true)
        let warmUp = try #require(entry.orderedSets.first { $0.type == .warmup })
        log.update(warmUp, loadLb: 95, reps: 8)
        log.log(warmUp, via: .row, restSeconds: 0)
        #expect(!WorkoutLog.hasWorkingSet(in: workout))
        #expect(log.finish(workout) == nil)
        #expect(log.activeWorkout() == nil)
    }

    @Test("a warm-up goes before the working sets")
    func warmup() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 185, reps: 8) }
        log.addSet(to: entry, warmup: true)
        let first = try #require(entry.orderedSets.first)
        #expect(first.type == .warmup)
        #expect(first.loadLb == 110)
    }

    @Test("logging a set stays inside its budget with a year of history on the phone")
    func logSetBudget() throws {
        let limit = try Self.budget("log_set")
        let year = (0..<150).map { day in
            String(
                format: "2025-%02d-%02d 07:00:00,Upper,Bench Press (Barbell),%d,8", 1 + day / 13, 1 + day % 13,
                135 + day)
        }
        let text = (["Date,Workout Name,Exercise Name,Weight (lbs),Reps"] + year).joined(separator: "\n")
        HistoryImporter(context: container.mainContext).apply(try HistoryFile.read(text), fileName: "year.csv")
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        let clock = ContinuousClock()
        let times = entry.orderedSets.map { set in
            clock.measure { log.log(set, via: .row, restSeconds: 90) }
        }
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "log_set took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    nonisolated static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/WorkoutLogTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
