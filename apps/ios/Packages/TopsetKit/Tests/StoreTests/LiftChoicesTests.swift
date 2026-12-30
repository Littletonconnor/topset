import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("What an empty workout offers")
struct LiftChoicesTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Finishes a workout of these lifts, 3 sets of 8 at `loadLb` each.
    private func train(_ ids: [String], loadLb: Double = 100, daysAgo: Double) throws {
        let date = Date.now.addingTimeInterval(-daysAgo * 86_400)
        let workout = log.start(at: date)
        for id in ids {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: loadLb, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
        }
        _ = log.finish(workout, at: date.addingTimeInterval(3600))
    }

    @Test("a first workout offers good first lifts, with no numbers")
    func firstWorkout() {
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.isEmpty)
        #expect(choices.starters.map(\.id) == Array(LiftChoices.starterIDs.prefix(LiftChoices.most)))
        #expect(choices.starters.allSatisfy { $0.figure == nil })
    }

    @Test("every starter is in the catalog")
    func startersExist() {
        #expect(LiftChoices.starterIDs.compactMap { Catalog.exercise($0)?.id } == LiftChoices.starterIDs)
    }

    @Test("the lifts done most come first, and yesterday's go last")
    func order() throws {
        let now = Date.now
        let day = { (ago: Double) in now.addingTimeInterval(-ago * 86_400) }
        let order = LiftChoices.order(
            ["squat": 8, "bench": 6, "row": 6, "curl": 2],
            last: ["squat": day(0), "bench": day(4), "row": day(3), "curl": day(5)],
            on: now)
        #expect(order == ["bench", "row", "curl", "squat"])
    }

    @Test("few lifts of their own, and starters fill the page without naming one twice")
    func fewLifts() throws {
        try train(["back-squat"], daysAgo: 3)
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.map(\.id) == ["back-squat"])
        #expect(choices.starters.count == LiftChoices.most - 1)
        #expect(!choices.starters.contains { $0.id == "back-squat" })
    }

    @Test("enough of their own, and only those show")
    func ownLifts() throws {
        try train(["back-squat", "barbell-row", "lat-pulldown", "barbell-curl"], daysAgo: 3)
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.count == 4)
        #expect(choices.starters.isEmpty)
    }

    @Test("a lift older than eight weeks is not one they do now")
    func oldLift() throws {
        try train(["back-squat"], daysAgo: 70)
        #expect(log.liftChoices(for: nil).own.isEmpty)
    }

    @Test("a lift taken out of the gym isn't offered")
    func removedLift() throws {
        try train(["back-squat"], daysAgo: 3)
        let profile = Profile(context: container.mainContext)
        let gym = profile.defaultGym(of: profile.create(name: "Sam", account: .none))
        gym.lifts.remove(["back-squat"])
        #expect(log.liftChoices(for: nil).own.isEmpty)
        #expect(!log.liftChoices(for: nil).starters.contains { $0.id == "back-squat" })
    }

    @Test(
        "the row says the set the lift then opens on",
        arguments: ["barbell-bench-press", "pull-up", "plank", "lat-pulldown", "dumbbell-curl"])
    func figure(_ id: String) throws {
        let exercise = try #require(Catalog.exercise(id))
        try train([id], daysAgo: 4)
        let shown = try #require(log.liftChoices(for: nil).own.first?.figure)
        let entry = log.add(exercise, to: log.start(), for: nil)
        let first = try #require(entry.orderedSets.first { $0.type.isWork })
        #expect(shown == entry.columns.figure(of: first.input, namesUnit: true))
    }

    @Test("reading them stays inside its budget with a year of history")
    func budget() throws {
        let lifts = [
            "Squat (Barbell)", "Bench Press (Barbell)", "Bent Over Row (Barbell)", "Overhead Press (Barbell)",
            "Lat Pulldown (Cable)", "Bicep Curl (Barbell)",
        ]
        var lines = ["Date,Workout Name,Exercise Name,Weight (lbs),Reps"]
        for day in stride(from: 3, to: 367, by: 3) {
            let date = LocalDate.string(for: Date.now.addingTimeInterval(Double(-day) * 86_400))
            for lift in lifts {
                for _ in 0..<3 { lines.append("\(date) 12:00:00,Full body,\(lift),95,8") }
            }
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "history.csv")
        let limit = try Self.budget("empty_workout")
        // One untimed read first: the process's first SwiftData fetch is a launch cost.
        #expect(log.liftChoices(for: nil).own.count == LiftChoices.most)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in clock.measure { _ = log.liftChoices(for: nil) } }
        // The fastest: the shared runner pausing the test only adds to a run; slower work slows them all.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "empty_workout took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/LiftChoicesTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
