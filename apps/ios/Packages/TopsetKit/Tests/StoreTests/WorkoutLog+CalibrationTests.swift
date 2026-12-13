import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: calibration")
struct WorkoutLogCalibrationTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a lift never logged is still finding its weight")
    func firstTime() throws {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        #expect(log.calibration(of: entry)?.state == .finding)
        #expect(log.isCalibrating(entry))
    }

    @Test("near-failure sessions count workouts with a set at RPE 9 or harder")
    func nearFailure() throws {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 115, reps: 8)
        log.log(set, via: .row, restSeconds: 0)
        #expect(log.nearFailureSessions() == 0)
        log.rate(set, rpe: 9)
        #expect(log.nearFailureSessions() == 1)
    }
}
