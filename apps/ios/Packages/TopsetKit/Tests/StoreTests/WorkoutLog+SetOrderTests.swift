import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Set order")
struct WorkoutLogSetOrderTests {
    let container: ModelContainer
    let log: WorkoutLog
    let bench: CatalogExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        bench = try #require(Catalog.exercise("barbell-bench-press"))
    }

    @Test("a set dropped on another goes just before it, and the positions run 1, 2, 3")
    func dropBefore() {
        let entry = log.add(bench, to: log.start(), for: nil)
        let sets = entry.orderedSets
        log.moveSet(sets[2], before: sets[0])
        #expect(entry.orderedSets.map(\.id) == [sets[2].id, sets[0].id, sets[1].id])
        #expect(entry.orderedSets.map(\.position) == [1, 2, 3])
    }

    @Test("with no target the set goes to the end")
    func toEnd() {
        let entry = log.add(bench, to: log.start(), for: nil)
        let sets = entry.orderedSets
        log.moveSet(sets[0], before: nil)
        #expect(entry.orderedSets.map(\.id) == [sets[1].id, sets[2].id, sets[0].id])
    }

    @Test("a set never moves to another lift, or onto itself")
    func staysWithItsLift() throws {
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: nil)
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let sets = entry.orderedSets
        log.moveSet(sets[0], before: squat.orderedSets[0])
        log.moveSet(sets[1], before: sets[1])
        #expect(entry.orderedSets.map(\.id) == sets.map(\.id))
        #expect(squat.orderedSets.count == 3)
    }

    @Test("Move up and Move down swap neighbours and stop at the ends")
    func upAndDown() {
        let entry = log.add(bench, to: log.start(), for: nil)
        let sets = entry.orderedSets
        log.moveSet(sets[1], by: -1)
        #expect(entry.orderedSets.map(\.id) == [sets[1].id, sets[0].id, sets[2].id])
        log.moveSet(sets[1], by: 1)
        #expect(entry.orderedSets.map(\.id) == sets.map(\.id))
        log.moveSet(sets[2], by: 1)
        log.moveSet(sets[0], by: -1)
        #expect(entry.orderedSets.map(\.id) == sets.map(\.id))
    }

    @Test("a set dropped on another takes its place, from above or below")
    func dropOnto() {
        let entry = log.add(bench, to: log.start(), for: nil)
        let sets = entry.orderedSets
        log.moveSet(sets[0], onto: sets[2])
        #expect(entry.orderedSets.map(\.id) == [sets[1].id, sets[2].id, sets[0].id])
        log.moveSet(sets[0], onto: sets[1])
        #expect(entry.orderedSets.map(\.id) == [sets[0].id, sets[1].id, sets[2].id])
    }

    @Test("a set made a warm-up joins the warm-ups, before the first working set")
    func madeWarmUp() {
        let entry = log.add(bench, to: log.start(), for: nil)
        log.addSet(to: entry)
        let sets = entry.orderedSets
        log.setType(sets[0], SetType.warmup)
        log.setType(sets[3], SetType.warmup)
        let expected: [String] = [sets[0].id, sets[3].id, sets[1].id, sets[2].id]
        #expect(entry.orderedSets.map(\.id) == expected)
        let types: [SetType] = entry.orderedSets.map(\.type)
        #expect(types == [SetType.warmup, SetType.warmup, SetType.working, SetType.working])
        #expect(entry.orderedSets.map(\.position) == [1, 2, 3, 4])
    }

    @Test("a warm-up made a working set leads the working sets, after the last warm-up")
    func madeWorking() {
        let entry = log.add(bench, to: log.start(), for: nil)
        let sets = entry.orderedSets
        log.setType(sets[1], SetType.warmup)
        log.setType(sets[2], SetType.warmup)
        #expect(entry.orderedSets.map(\.id) == [sets[1].id, sets[2].id, sets[0].id])
        log.setType(sets[1], SetType.working)
        #expect(entry.orderedSets.map(\.id) == [sets[2].id, sets[1].id, sets[0].id])
        let types: [SetType] = entry.orderedSets.map(\.type)
        #expect(types == [SetType.warmup, SetType.working, SetType.working])
    }
}
