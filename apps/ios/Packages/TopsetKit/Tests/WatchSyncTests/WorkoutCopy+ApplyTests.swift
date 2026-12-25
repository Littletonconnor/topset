import Foundation
import Testing
import Training

@testable import WatchSync

@Suite("Commands on the Watch's copy")
struct WorkoutCopyApplyTests {
    private func logged(_ id: String, at date: Date = noon, load: Double = 225) -> WatchCommand.Action {
        .set(
            .init(
                setID: id, liftID: "squat", figure: SetInput(type: .working, loadLb: load, reps: 5, rpe: nil),
                loggedAt: date))
    }

    private func after(_ actions: [WatchCommand.Action]) -> WorkoutCopy {
        var copy = sampleWorkout()
        for (index, action) in actions.enumerated() {
            copy.apply(WatchCommand(number: index + 1, workoutID: "ses", madeAt: noon, action: action))
        }
        return copy
    }

    @Test("logging a set takes its numbers and starts its rest")
    func logs() {
        let copy = after([logged("s1", load: 230)])
        #expect(copy.row("s1")?.figure.loadLb == 230)
        #expect(copy.restEndsAt == noon.addingTimeInterval(180))
        #expect(copy.restSeconds == 180)
    }

    @Test("the same command twice changes nothing")
    func twice() {
        #expect(after([logged("s1"), logged("s1")]) == after([logged("s1")]))
    }

    @Test("rating a set leaves the rest running; taking it back ends it")
    func ratesAndUndoes() {
        let rated = SetInput(type: .working, loadLb: 225, reps: 5, rpe: 9)
        let copy = after([logged("s1"), .set(.init(setID: "s1", liftID: "squat", figure: rated, loggedAt: noon))])
        #expect(copy.row("s1")?.figure.rpe == 9)
        #expect(copy.restEndsAt != nil)
        let undone = after([logged("s1"), .set(.init(setID: "s1", liftID: "squat", figure: rated, loggedAt: nil))])
        #expect(undone.row("s1")?.isLogged == false)
        #expect(undone.restEndsAt == nil)
    }

    @Test("no rest inside a superset's round or after a lift's last set")
    func rests() {
        #expect(after([logged("a1")]).restEndsAt == nil)
        #expect(after([logged("a1"), logged("b1")]).restEndsAt == noon.addingTimeInterval(90))
        #expect(after([logged("s1"), logged("s2"), logged("s3")]).restEndsAt == nil)
    }

    @Test("adds a set like the last, once")
    func addsSet() {
        let copy = after([logged("s1"), .addSet(liftID: "squat", setID: "s4"), .addSet(liftID: "squat", setID: "s4")])
        #expect(copy.blocks[0].map(\.id) == ["w1", "s1", "s2", "s3", "s4"])
        #expect(copy.row("s4")?.isLogged == false)
    }

    @Test("skipping keeps what was logged, and drops a lift with nothing")
    func skips() {
        let copy = after([logged("s1"), .skip(liftID: "squat"), .skip(liftID: "curl")])
        #expect(copy.blocks.map { $0.map(\.id) } == [["s1"], ["b1", "b2"]])
        #expect(copy.lifts.map(\.id) == ["squat", "push"])
    }

    @Test("another workout's command, or one for a set that is gone, does nothing")
    func strangers() {
        var copy = sampleWorkout()
        copy.apply(WatchCommand(number: 1, workoutID: "other", madeAt: noon, action: logged("s1")))
        copy.apply(WatchCommand(number: 2, workoutID: "ses", madeAt: noon, action: logged("gone")))
        #expect(copy == sampleWorkout())
    }

    @Test("a command from the other side lands inside its budget")
    func budget() throws {
        let limit = try Self.budget("watch_apply_command")
        let clock = ContinuousClock()
        let command = WatchCommand(number: 1, workoutID: "ses", madeAt: noon, action: logged("b2"))
        let fastest = (0..<20).map { _ in
            var copy = sampleWorkout()
            return clock.measure { copy.apply(command) }
        }.min()
        #expect(try #require(fastest) < .milliseconds(limit))
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/WatchSyncTests/WorkoutCopy+ApplyTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
