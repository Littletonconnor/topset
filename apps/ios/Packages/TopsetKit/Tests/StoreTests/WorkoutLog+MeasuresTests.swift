import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Holds, carries and cardio in a workout")
struct WorkoutLogMeasuresTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a plank starts at 0:30 a set and climbs five seconds once every set holds it")
    func plank() throws {
        let plank = try #require(Catalog.exercise("plank"))
        let workout = log.start()
        let entry = log.add(plank, to: workout, for: nil)
        #expect(entry.measure?.seconds == Bounds(min: 30, max: 60))
        #expect(entry.orderedSets.allSatisfy { $0.durationS == 30 && $0.reps == nil })
        for set in entry.orderedSets {
            log.measure(set, durationS: 40, distanceM: nil)
            log.log(set, via: .row, restSeconds: 0)
        }
        let next = try #require(log.finish(workout)?.nextTimes.first)
        #expect(next.decision == .addTime)
        let again = log.add(plank, to: log.start(), for: nil)
        #expect(again.orderedSets.first?.durationS == 45)
    }

    @Test("a carry starts at 40 yd and keeps its weight and distance")
    func carry() throws {
        let carry = try #require(Catalog.exercise("farmer-s-carry"))
        let workout = log.start()
        let entry = log.add(carry, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        #expect(set.distanceM == 40 * DistanceSymbol.metresPerYard)
        log.update(set, loadLb: 70, reps: nil)
        log.measure(set, durationS: nil, distanceM: 50 * DistanceSymbol.metresPerYard)
        #expect(entry.columns.figure(of: set.input) == "70 × 50 yd")
    }

    @Test("a hold logged before time had a field still reads as seconds")
    func legacyHold() throws {
        let plank = try #require(Catalog.exercise("plank"))
        let entry = log.add(plank, to: log.start(), for: nil)
        let set = try #require(entry.orderedSets.first)
        log.measure(set, durationS: nil, distanceM: nil)
        log.update(set, loadLb: nil, reps: 50)
        #expect(entry.columns.figure(of: set.input) == "0:50")
    }
}
