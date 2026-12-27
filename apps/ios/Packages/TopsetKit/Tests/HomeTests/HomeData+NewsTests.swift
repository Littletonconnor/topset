import Foundation
import SwiftData
import Testing
import Training

@testable import Home
@testable import Store

@MainActor
@Suite("How far a lift has come, on Today")
struct HomeDataNewsTests {
    private let container: ModelContainer
    private let log: WorkoutLog
    private let now = LocalDate.date(from: "2026-12-24")?.addingTimeInterval(43_200) ?? .distantPast

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with three sets of bench at `load` × 5.
    private func bench(_ load: Double, daysAgo: Double) throws {
        let start = now.addingTimeInterval(-daysAgo * 86_400)
        let workout = log.start(at: start)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in entry.orderedSets.prefix(3) {
            log.update(set, loadLb: load, reps: 5)
            log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
        }
        _ = log.finish(workout, at: start.addingTimeInterval(1800))
    }

    @Test("a gain counts from the workouts History reads, further back than Home's 12 weeks")
    func gainReadsBack() async throws {
        // 200 lb in September; October, the month a gain counts from, holds only 185 within Home's 12 weeks.
        try bench(200, daysAgo: 100)
        try bench(185, daysAgo: 82)
        try bench(215, daysAgo: 2)
        try bench(215, daysAgo: 1)
        let data = await HomeData.load(from: container, now: now)
        let lift = try #require(data.lifts["barbell-bench-press"])
        let trend = await LiftTrendQuery.load(since: now.addingTimeInterval(-180 * 86_400), from: container)
        let history = try #require(trend["barbell-bench-press"]?.history)
        #expect(lift.gain == LiftGain(LiftNumber(history, bodyweight: false), now: now))
        #expect(lift.gain?.gained == "15 lb")
    }
}
