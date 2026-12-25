import Foundation
import Testing
import Training

@testable import WatchSync

let noon = Date(timeIntervalSince1970: 1_798_200_000)

/// Squat with a warm-up and three sets, then a curl and push-down superset of two rounds.
func sampleWorkout() -> WorkoutCopy {
    var curl = WorkoutCopy.Lift(id: "curl", name: "Curl", loadingType: .dumbbell)
    curl.place = "A"
    var pushDown = WorkoutCopy.Lift(id: "push", name: "Push-down", loadingType: .cable)
    pushDown.place = "B"
    func row(_ id: String, _ load: Double, rest: Int, type: SetType = .working) -> WorkoutCopy.Row {
        let lift = id.hasPrefix("a") ? "curl" : id.hasPrefix("b") ? "push" : "squat"
        let figure = SetInput(type: type, loadLb: load, reps: 5, rpe: nil)
        return .init(id: id, liftID: lift, figure: figure, restSeconds: rest, asksEffort: type == .working)
    }
    return WorkoutCopy(
        id: "ses", name: "Lower A", startedAt: noon,
        lifts: [.init(id: "squat", name: "Back squat"), curl, pushDown],
        blocks: [
            [
                row("w1", 135, rest: 60, type: .warmup), row("s1", 225, rest: 180), row("s2", 225, rest: 180),
                row("s3", 225, rest: 180),
            ],
            [row("a1", 30, rest: 0), row("b1", 50, rest: 90), row("a2", 30, rest: 0), row("b2", 50, rest: 90)],
        ])
}

@Suite("Finding the place in a workout")
struct WorkoutCopyTests {
    @Test("the next set follows the lift last worked on, and passes warm-ups left behind")
    func next() {
        var copy = sampleWorkout()
        #expect(copy.next?.id == "w1")
        copy.blocks[0][1].loggedAt = noon
        #expect(copy.next?.id == "s2")
        #expect(copy.progress.done == 1)
        #expect(copy.progress.total == 7)
        copy.blocks[1][0].loggedAt = noon.addingTimeInterval(60)
        #expect(copy.next?.id == "b1")
        for index in 0..<4 { copy.blocks[1][index].loggedAt = noon.addingTimeInterval(120) }
        #expect(copy.next?.id == "s2")
    }

    @Test("names a set by its place in its lift, with the superset's letter")
    func place() throws {
        let copy = sampleWorkout()
        #expect(copy.place(of: try #require(copy.row("w1"))) == SetPlace(kind: .warmUp))
        #expect(copy.place(of: try #require(copy.row("s2"))) == SetPlace(kind: .working, number: 2, count: 3))
        #expect(
            copy.place(of: try #require(copy.row("b2")))
                == SetPlace(kind: .working, number: 2, count: 2, letter: "B"))
    }

    @Test("a warm-up alone is nothing to keep")
    func workingSet() {
        var copy = sampleWorkout()
        copy.blocks[0][0].loggedAt = noon
        #expect(!copy.hasWorkingSet)
        copy.blocks[0][1].loggedAt = noon
        #expect(copy.hasWorkingSet)
    }
}

/// A budget's limit in milliseconds from perf-budgets.json at the repo root.
func budgetMilliseconds(_ id: String, file: String = #filePath) throws -> Int {
    var root = URL(filePath: file)
    // Tests/WatchSyncTests/WorkoutCopyTests.swift is seven levels below the root.
    for _ in 0..<7 { root.deleteLastPathComponent() }
    let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let budgets = object?["budgets"] as? [[String: Any]] ?? []
    return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
}
