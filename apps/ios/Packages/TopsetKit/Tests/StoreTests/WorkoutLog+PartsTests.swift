import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: rest-pause, myo-reps and drop sets")
struct WorkoutLogPartsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A machine lift with two working sets at 100 × 12, in `scheme`.
    private func lift(_ scheme: Prescription.Scheme, minis: Int? = nil, drop: Int? = nil) throws -> WorkoutExercise {
        let entry = log.add(try #require(Catalog.exercise("leg-extension")), to: log.start(), for: nil)
        for set in entry.orderedSets where set.type != .warmup { log.update(set, loadLb: 100, reps: 12) }
        log.setScheme(SchemeSettings(scheme, miniSets: minis, dropPct: drop), on: entry)
        return entry
    }

    /// Logs `set` as the screen does: plans its next part first.
    private func logged(_ set: WorkoutSet, reps: Int? = nil) {
        if let reps { log.update(set, loadLb: set.loadLb, reps: reps) }
        log.planPart(after: set)
        log.log(set, via: .row, restSeconds: 0)
    }

    private func next(_ entry: WorkoutExercise) throws -> WorkoutSet {
        try #require(entry.orderedSets.first { !$0.isLogged })
    }

    @Test("rest-pause plans its mini sets at the same weight one at a time, then the next working set")
    func restPause() throws {
        let entry = try lift(.restPause, minis: 2)
        let first = try #require(entry.orderedSets.first { $0.type == .working })
        logged(first)
        let mini = try next(entry)
        #expect(mini.type == .mini)
        #expect(mini.loadLb == 100)
        #expect(mini.reps == 4)
        logged(mini, reps: 5)
        logged(try next(entry), reps: 3)
        #expect(try next(entry).type == .working)
        #expect(entry.orderedSets.filter(\.isLogged).map(\.type) == [.working, .mini, .mini])
        #expect(entry.scheme == .restPause)
    }

    @Test("myo-reps go on until a mini comes in under 3")
    func myoReps() throws {
        let entry = try lift(.myoReps)
        logged(try #require(entry.orderedSets.first { $0.type == .working }), reps: 18)
        logged(try next(entry), reps: 4)
        logged(try next(entry), reps: 3)
        logged(try next(entry), reps: 2)
        #expect(try next(entry).type == .working)
        #expect(entry.orderedSets.count(where: { $0.type == .mini }) == 3)
    }

    @Test("a drop is lighter by the style's share, snapped down, at the reps before")
    func drop() throws {
        let entry = try lift(.drop, minis: 1, drop: 25)
        logged(try #require(entry.orderedSets.first { $0.type == .working }), reps: 9)
        let drop = try next(entry)
        #expect(drop.type == .drop)
        #expect((drop.loadLb ?? 100) <= 75)
        #expect(drop.reps == 9)
    }

    @Test("taking a set back, skipping a part or changing the style drops the parts still planned")
    func tidy() throws {
        let entry = try lift(.restPause, minis: 2)
        let working = entry.orderedSets.filter { $0.type == .working }
        logged(working[0])
        #expect(try next(entry).type == .mini)
        log.unlog(working[0])
        #expect(!entry.orderedSets.contains { $0.type == .mini })
        logged(working[0])
        logged(working[1])
        #expect(entry.orderedSets.count(where: { $0.type == .mini }) == 1)
        log.setScheme(SchemeSettings(.straight), on: entry)
        #expect(!entry.orderedSets.contains { $0.type == .mini })
        #expect(entry.style == nil)
    }

    @Test("adding warm-ups keeps a planned mini set right after its working set")
    func warmUpsAfterParts() throws {
        let entry = try lift(.restPause, minis: 2)
        logged(try #require(entry.orderedSets.first { $0.type == .working }))
        log.setWarmUps(entry, on: true)
        let sets = entry.orderedSets
        #expect(Set(sets.map(\.position)).count == sets.count)
        let mini = try #require(sets.firstIndex { $0.type == .mini })
        #expect(sets[mini - 1].type == .working)
        #expect(sets[mini - 1].isLogged)
    }

    @Test("straight sets and back-offs plan no parts")
    func noParts() throws {
        let entry = try lift(.straight)
        logged(try #require(entry.orderedSets.first { $0.type == .working }))
        #expect(!entry.orderedSets.contains { $0.type.isPart })
    }
}
