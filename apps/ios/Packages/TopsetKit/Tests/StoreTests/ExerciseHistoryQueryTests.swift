import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Reading lifts' histories")
struct ExerciseHistoryQueryTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Two logged sets of each lift, a third left undone, on a workout that is finished or still running.
    private func workout(_ lifts: [String], load: Double, daysAgo: Double, finished: Bool = true) throws {
        let start = Date.now.addingTimeInterval(-daysAgo * 86_400)
        let workout = log.start(at: start)
        for id in lifts {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for (index, set) in entry.orderedSets.prefix(2).enumerated() {
                log.update(set, loadLb: load, reps: 8 - index)
                log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
            }
        }
        if finished { _ = log.finish(workout, at: start.addingTimeInterval(3600)) }
    }

    @Test("a lift's page holds its own logged sets in order, newest workout first, and no running workout")
    func oneLift() async throws {
        try workout(["back-squat", "barbell-bench-press"], load: 185, daysAgo: 9)
        try workout(["barbell-bench-press"], load: 190, daysAgo: 2)
        try workout(["barbell-bench-press"], load: 500, daysAgo: 0, finished: false)
        let history = await ExerciseHistoryQuery.load("barbell-bench-press", from: container)
        #expect(history.sessions.map { $0.sets.map(\.loadLb) } == [[190, 190], [185, 185]])
        #expect(history.sessions.map { $0.sets.map(\.reps) } == [[8, 7], [8, 7]])
    }

    @Test("History's list holds every lift's sessions since the day asked for")
    func everyLift() async throws {
        try workout(["back-squat"], load: 205, daysAgo: 40)
        try workout(["back-squat", "barbell-bench-press"], load: 215, daysAgo: 5)
        try workout(["back-squat"], load: 225, daysAgo: 1)
        let since = Date.now.addingTimeInterval(-10 * 86_400)
        let trends = await LiftTrendQuery.load(since: since, from: container)
        #expect(Set(trends.keys) == ["back-squat", "barbell-bench-press"])
        #expect(trends["back-squat"]?.values.count == 2)
        #expect(trends["barbell-bench-press"]?.values.count == 1)
    }
}
