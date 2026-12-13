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

    @Test("asking whether a lift is still calibrating fits a frame with years of history")
    func fast() throws {
        let press = try #require(Catalog.exercise("overhead-press"))
        let day: TimeInterval = 86_400
        for index in 0..<300 {
            let date = Date.now.addingTimeInterval(-Double(300 - index) * 2 * day)
            let workout = log.start(at: date)
            let entry = log.add(press, to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: 115, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 9)
            }
            _ = log.finish(workout, at: date)
        }
        let entry = log.add(press, to: log.start(), for: nil)
        let runs = 10
        let elapsed = ContinuousClock().measure { for _ in 0..<runs { _ = log.isCalibrating(entry) } }
        // Read once when the workout opens; a frame's main-thread budget is 8 ms.
        #expect(elapsed / runs < .milliseconds(8))
    }
}
