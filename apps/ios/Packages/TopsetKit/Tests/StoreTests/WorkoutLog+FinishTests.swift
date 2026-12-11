import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Finishing a workout with the lifter's settings")
struct WorkoutLogFinishTests {
    let container: ModelContainer
    let log: WorkoutLog
    let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        athlete = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .muscle, experience: .intermediate)
    }

    private func finishBench(at loadLb: Double) throws -> WorkoutResult.NextTime? {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: athlete)
        for set in entry.orderedSets {
            log.update(set, loadLb: loadLb, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        return try #require(log.finish(workout)).nextTimes.first
    }

    @Test("fixed progression keeps the weight")
    func fixed() throws {
        athlete.preferences?.progression = .fixed
        #expect(try finishBench(at: 185)?.loadLb == 185)
    }

    @Test("the barbell step comes from Settings")
    func step() throws {
        athlete.preferences?.stepBarbellLb = 10
        #expect(try finishBench(at: 185)?.loadLb == 195)
    }
}
