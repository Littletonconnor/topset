import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: a lighter day")
struct WorkoutLogLighterDayTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Three earlier overhead press sessions, 100 × 8 @ 8, so Topset knows the lift.
    private func history() throws {
        let press = try #require(Catalog.exercise("overhead-press"))
        for weeksAgo in [3, 2, 1] {
            let date = Date.now.addingTimeInterval(-Double(weeksAgo) * 7 * 86_400)
            let workout = log.start(at: date)
            let entry = log.add(press, to: workout, for: nil)
            while entry.orderedSets.count < 3 { log.addSet(to: entry) }
            for set in entry.orderedSets {
                log.update(set, loadLb: 100, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
    }

    /// Today's press: a warm-up, then 3 working sets at the given load, the
    /// first logged at `reps` and rated `rpe`.
    private func today(rpe: Double, first set: (loadLb: Double, reps: Int) = (100, 8)) throws -> (
        WorkoutExercise, WorkoutSet
    ) {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        while entry.orderedSets.count < 3 { log.addSet(to: entry) }
        for working in entry.orderedSets { log.update(working, loadLb: set.loadLb, reps: 8) }
        log.addSet(to: entry, warmup: true)
        let first = try #require(entry.orderedSets.first { $0.type == .working })
        log.update(first, loadLb: set.loadLb, reps: set.reps)
        log.log(first, via: .row, restSeconds: 0)
        log.rate(first, rpe: rpe)
        return (entry, first)
    }

    @Test("a first set far heavier than usual offers 5% off, and taking it moves the sets still to come")
    func offered() throws {
        try history()
        // e1RM about 133: 100 × 6 should feel near RPE 6, so RPE 10 is 4 points heavier.
        let (entry, first) = try today(rpe: 10, first: (100, 6))
        let day = try #require(log.lighterDay(after: first))
        #expect(day.because.hasPrefix("First set felt heavier than usual."))
        let change = try #require(log.take(day))
        let rest = entry.orderedSets.filter { $0.type != .warmup && !$0.isLogged }
        #expect(rest.count == 2)
        #expect(rest.allSatisfy { ($0.loadLb ?? 0) < 100 })
        #expect(first.loadLb == 100)
        log.undo(change)
        #expect(rest.allSatisfy { $0.loadLb == 100 })
    }

    @Test("the offer stays open until the next working set is logged, and taking it reports the new load")
    func staysOpen() throws {
        try history()
        let (entry, first) = try today(rpe: 10, first: (100, 6))
        let day = try #require(log.lighterDay(after: first))
        #expect(day.isOpen)
        let second = try #require(entry.orderedSets.first { $0.type == .working && !$0.isLogged })
        log.log(second, via: .row, restSeconds: 0)
        #expect(!day.isOpen)
        log.unlog(second)
        let change = try #require(log.take(day))
        #expect(change.loadLb == day.loadLb)
        #expect(!day.isOpen)
    }

    @Test("a first set that felt as its e1RM predicts offers nothing")
    func asExpected() throws {
        try history()
        // e1RM about 133: 100 × 8 should feel near RPE 8.
        let (_, first) = try today(rpe: 8)
        #expect(log.lighterDay(after: first) == nil)
    }

    @Test("4 or more reps left offers nothing")
    func openEnded() throws {
        try history()
        let (_, first) = try today(rpe: 6)
        #expect(log.lighterDay(after: first) == nil)
    }

    @Test("only the first working set offers, and never a warm-up")
    func firstOnly() throws {
        try history()
        let (entry, _) = try today(rpe: 8)
        let second = try #require(entry.orderedSets.first { $0.type == .working && !$0.isLogged })
        log.log(second, via: .row, restSeconds: 0)
        log.rate(second, rpe: 10)
        #expect(log.lighterDay(after: second) == nil)
        let warmUp = try #require(entry.orderedSets.first { $0.type == .warmup })
        log.log(warmUp, via: .row, restSeconds: 0)
        log.rate(warmUp, rpe: 10)
        #expect(warmUp.rpe == nil)
        #expect(log.lighterDay(after: warmUp) == nil)
    }

    @Test("a lift still finding its weight offers nothing: its sets already move the load")
    func finding() throws {
        let (_, first) = try today(rpe: 10)
        #expect(log.lighterDay(after: first) == nil)
    }
}
