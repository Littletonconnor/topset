import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Exercise stats query")
struct ExerciseStatsQueryTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func insert(_ id: String, next: Double?) {
        let stats = ExerciseStats(exerciseID: id, name: id, performedAt: .now)
        stats.nextLoadLb = next
        container.mainContext.insert(stats)
    }

    @Test("next loads come from your own history, only for the exercises asked for")
    func nextLoads() {
        insert("back-squat", next: 245)
        insert("barbell-bench-press", next: 195)
        insert("plank", next: nil)
        let loads = ExerciseStatsQuery.nextLoads(
            for: ["back-squat", "plank", "barbell-row"], in: container.mainContext)
        #expect(loads == ["back-squat": 245])
    }

    @Test("a whole program's next loads take well under a frame")
    func nextLoadsAreFast() {
        for index in 0..<300 { insert("exercise-\(index)", next: Double(100 + index)) }
        let program = Set((0..<30).map { "exercise-\($0 * 7)" })
        let runs = 20
        let elapsed = ContinuousClock().measure {
            for _ in 0..<runs { _ = ExerciseStatsQuery.nextLoads(for: program, in: container.mainContext) }
        }
        // The main-thread budget per change is 8 ms; this keeps a wide margin.
        #expect(elapsed / runs < .milliseconds(4))
    }
}
