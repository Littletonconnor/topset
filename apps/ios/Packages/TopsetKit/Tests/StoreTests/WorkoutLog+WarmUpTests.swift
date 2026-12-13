import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: warm-ups")
struct WorkoutLogWarmUpTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func press() throws -> WorkoutExercise {
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: workout, for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 115, reps: 8) }
        return entry
    }

    @Test("turning warm-ups on puts the ramp before the working sets")
    func on() throws {
        let entry = try press()
        let working = entry.orderedSets.count
        let ramp = log.warmUpSteps(for: entry).count
        #expect(ramp >= 2)
        log.setWarmUps(entry, on: true)
        let types = entry.orderedSets.map(\.type)
        #expect(types.prefix(ramp).allSatisfy { $0 == .warmup })
        #expect(types.dropFirst(ramp).allSatisfy { $0 != .warmup })
        #expect(entry.orderedSets.count == working + ramp)
        #expect(entry.orderedSets.map(\.position) == Array(1...(working + ramp)))
    }

    @Test("turning warm-ups off keeps the ones already logged")
    func off() throws {
        let entry = try press()
        log.setWarmUps(entry, on: true)
        let first = try #require(entry.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)
        log.setWarmUps(entry, on: false)
        let warmups = entry.orderedSets.filter { $0.type == .warmup }
        #expect(warmups.count == 1)
        #expect(warmups.first?.isLogged == true)
    }

    @Test("turning warm-ups on again carries on after the ones logged")
    func again() throws {
        let entry = try press()
        let ramp = log.warmUpSteps(for: entry).count
        log.setWarmUps(entry, on: true)
        let first = try #require(entry.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)
        log.setWarmUps(entry, on: false)
        log.setWarmUps(entry, on: true)
        let loads = entry.orderedSets.filter { $0.type == .warmup }.compactMap(\.loadLb)
        #expect(loads.count == ramp)
        #expect(loads == loads.sorted())
        #expect(Set(loads).count == ramp)
    }
}
