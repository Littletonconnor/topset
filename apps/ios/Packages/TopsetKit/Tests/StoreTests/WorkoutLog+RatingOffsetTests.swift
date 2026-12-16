import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: rating offset")
struct WorkoutLogRatingOffsetTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Weekly bench: two sets of 185 × 8 rated 8, then 185 × 12 rated 9, so
    /// each week's 8s are beaten by two reps the next.
    private func beatenWeeks(_ weeks: Int) throws {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        for weeksAgo in (1...weeks).reversed() {
            let date = Date.now.addingTimeInterval(-Double(weeksAgo) * 7 * 86_400)
            let workout = log.start(at: date)
            let entry = log.add(bench, to: workout, for: nil)
            while entry.orderedSets.count < 3 { log.addSet(to: entry) }
            for (index, set) in entry.orderedSets.enumerated() {
                log.update(set, loadLb: 185, reps: index == 2 ? 12 : 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: index == 2 ? 9 : 8)
            }
            _ = log.finish(workout, at: date)
        }
    }

    @Test("with nothing logged, nothing is learned and ratings read as logged")
    func nothing() {
        let offset = log.ratingOffset()
        #expect(offset.sessions == 0)
        #expect(offset.applied == 0)
    }

    @Test("8s beaten by two reps week after week: ratings run easy, read a rep or more easier")
    func learned() throws {
        try beatenWeeks(6)
        let offset = log.ratingOffset()
        #expect(offset.sessions >= 4)
        #expect(offset.reps > 1)
        #expect(offset.applied >= 1)
    }
}
