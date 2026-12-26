import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Home

@MainActor
@Suite("Facts under the pinned cards")
struct HomeDataFactsTests {
    let container: ModelContainer
    let log: WorkoutLog
    /// Last week's Wednesday at noon: workouts an hour or days before it stay
    /// in their week whenever the tests run, Monday just after midnight included.
    let now: Date = {
        let calendar = Calendar.iso
        let week = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
        return calendar.date(byAdding: .hour, value: -7 * 24 + 2 * 24 + 12, to: week) ?? .now
    }()

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with three logged sets of each lift at `load` × 5.
    private func workout(_ lifts: [String], load: Double, daysAgo: Double) throws {
        let start = now.addingTimeInterval(-daysAgo * 86_400 - 3600)
        let workout = log.start(at: start)
        for id in lifts {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets.prefix(3) {
                log.update(set, loadLb: load, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
            }
        }
        _ = log.finish(workout, at: start.addingTimeInterval(1800))
    }

    @Test("a new best says how much it beat the last one by, and since when")
    func recordGain() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 20)
        try workout(["barbell-bench-press"], load: 185, daysAgo: 15)
        try workout(["barbell-bench-press"], load: 195, daysAgo: 1)
        let record = try #require(await HomeData.load(from: container, now: now).latestRecord)
        #expect(record.gain?.pounds == 10)
        // The last day at the weight it beat, not the first.
        #expect(record.gain?.since == now.addingTimeInterval(-15 * 86_400 - 3600))
    }

    @Test("a new best is held against the best before it, however long ago that was")
    func recordGainPastTwelveWeeks() async throws {
        try workout(["barbell-bench-press"], load: 190, daysAgo: 120)
        try workout(["barbell-bench-press"], load: 175, daysAgo: 20)
        try workout(["barbell-bench-press"], load: 195, daysAgo: 1)
        let record = try #require(await HomeData.load(from: container, now: now).latestRecord)
        #expect(record.gain?.pounds == 5)
        #expect(record.gain?.since == now.addingTimeInterval(-120 * 86_400 - 3600))
    }
}
