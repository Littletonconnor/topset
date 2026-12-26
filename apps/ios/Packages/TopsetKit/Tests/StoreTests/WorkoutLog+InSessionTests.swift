import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: loads during a workout")
struct WorkoutLogInSessionTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Overhead press, 3 × 8–10 @ 7–8 at 100, with two warm-ups before.
    private func press() throws -> WorkoutExercise {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        entry.repsMin = 8
        entry.repsMax = 10
        entry.rpeMin = 7
        entry.rpeMax = 8
        while entry.orderedSets.count < 3 { log.addSet(to: entry) }
        for set in entry.orderedSets { log.update(set, loadLb: 100, reps: 8) }
        log.addSet(to: entry, warmup: true)
        log.addSet(to: entry, warmup: true)
        return entry
    }

    private func working(_ entry: WorkoutExercise) -> [WorkoutSet] {
        entry.orderedSets.filter { $0.type != .warmup }
    }

    private func done(_ set: WorkoutSet, reps: Int, rpe: Double?) {
        log.update(set, loadLb: set.loadLb, reps: reps)
        log.log(set, via: .row, restSeconds: 0)
        log.rate(set, rpe: rpe)
    }

    @Test("a warm-up never takes RPE and never moves the working sets")
    func warmUp() throws {
        let entry = try press()
        let last = try #require(entry.orderedSets.last { $0.type == .warmup })
        done(last, reps: 5, rpe: 6)
        #expect(last.rpe == nil)
        #expect(log.adjustLoads(after: last, learning: true) == nil)
        #expect(working(entry).allSatisfy { $0.loadLb == 100 })
    }

    @Test("a first set a step ahead of the rest is judged on the fewer reps it starts from, and moves nothing")
    func firstSetsAhead() throws {
        let entry = try press()
        entry.targetLoadLb = 85
        let sets = working(entry)
        log.update(sets[2], loadLb: 85, reps: 10)
        // Six reps is short of 8 to 10, but right where a set starts on a big step up.
        done(sets[0], reps: 6, rpe: 8)
        #expect(log.adjustLoads(after: sets[0], learning: false) == nil)
        #expect(sets.map(\.loadLb) == [100, 100, 85])
    }

    @Test("an easy first working set raises the sets still to come, and Undo puts them back")
    func firstSetRaise() throws {
        let entry = try press()
        let sets = working(entry)
        // Two reps past the 8–10 range with 4+ left: three points under target.
        done(sets[0], reps: 12, rpe: 6)
        let change = try #require(log.adjustLoads(after: sets[0], learning: true))
        #expect(sets[0].loadLb == 100)
        #expect(sets.dropFirst().allSatisfy { ($0.loadLb ?? 0) > 100 })
        log.undo(change)
        #expect(sets.allSatisfy { $0.loadLb == 100 })
    }

    @Test("a working set two points over target lowers the sets still to come, and Undo puts them back")
    func tooHard() throws {
        let entry = try press()
        let sets = working(entry)
        done(sets[0], reps: 8, rpe: 10)
        let change = try #require(log.adjustLoads(after: sets[0], learning: true))
        #expect(change.because.hasPrefix("That was RPE 10."))
        #expect(sets[0].loadLb == 100)
        #expect(sets.dropFirst().allSatisfy { ($0.loadLb ?? 0) < 100 })
        log.undo(change)
        #expect(sets.allSatisfy { $0.loadLb == 100 })
    }

    @Test("a set on target holds, and a weight the lifter typed is kept")
    func holds() throws {
        let entry = try press()
        let sets = working(entry)
        done(sets[0], reps: 9, rpe: 8)
        #expect(log.adjustLoads(after: sets[0], learning: true) == nil)
        log.update(sets[2], loadLb: 110, reps: 8)
        done(sets[1], reps: 8, rpe: 10)
        #expect(log.adjustLoads(after: sets[1], learning: true) == nil)
        #expect(sets[2].loadLb == 110)
    }

    @Test("asking twice moves the loads once")
    func once() throws {
        let entry = try press()
        let sets = working(entry)
        done(sets[0], reps: 8, rpe: 10)
        #expect(log.adjustLoads(after: sets[0], learning: true) != nil)
        #expect(log.adjustLoads(after: sets[0], learning: true) == nil)
    }
}

extension WorkoutLogInSessionTests {
    @Test("in a deload an easy set never makes the rest heavier, and a hard one still lightens them")
    func deload() throws {
        let entry = try press()
        entry.workout?.deload = true
        let sets = working(entry)
        done(sets[0], reps: 12, rpe: 6)
        #expect(log.adjustLoads(after: sets[0], learning: true) == nil)
        done(sets[1], reps: 8, rpe: 10)
        #expect(log.adjustLoads(after: sets[1], learning: true) != nil)
        #expect((sets[2].loadLb ?? 0) < 100)
    }

    @Test("one point over eases a lift Topset knows, though the first set was on target, and an easy set holds")
    func knownLift() throws {
        let entry = try press()
        log.addSet(to: entry)
        entry.repsMin = 5
        entry.repsMax = 7
        let sets = working(entry)
        for set in sets { log.update(set, loadLb: 115, reps: 7) }
        done(sets[0], reps: 7, rpe: 8)
        #expect(log.adjustLoads(after: sets[0], learning: false) == nil)
        done(sets[1], reps: 7, rpe: 9)
        let change = try #require(log.adjustLoads(after: sets[1], learning: false))
        #expect(change.because == "That was RPE 9. Next set 110.")
        #expect(sets.map(\.loadLb) == [115, 115, 110, 110])
        #expect(sets.map(\.reps) == [7, 7, 7, 7])
        done(sets[2], reps: 7, rpe: 5)
        #expect(log.adjustLoads(after: sets[2], learning: false) == nil)
        // Rating an earlier set again moves nothing: a later one has already answered.
        #expect(log.adjustLoads(after: sets[1], learning: false) == nil)
    }

    @Test("a hard bodyweight set takes reps off the sets still to come, and Undo puts them back")
    func fewerReps() throws {
        let entry = log.add(try #require(Catalog.exercise("pull-up")), to: log.start(), for: nil)
        (entry.repsMin, entry.repsMax, entry.rpeMin, entry.rpeMax) = (6, 10, 7, 8)
        while entry.orderedSets.count < 3 { log.addSet(to: entry) }
        let sets = working(entry)
        for set in sets { log.update(set, loadLb: nil, reps: 10) }
        done(sets[0], reps: 10, rpe: 9)
        let change = try #require(log.adjustLoads(after: sets[0], learning: false))
        #expect(change.reps == 8)
        #expect(sets.map(\.reps) == [10, 8] + sets.dropFirst(2).map { _ in 8 })
        #expect(sets.allSatisfy { $0.loadLb == nil })
        log.undo(change)
        #expect(sets.allSatisfy { $0.reps == 10 })
    }
}
