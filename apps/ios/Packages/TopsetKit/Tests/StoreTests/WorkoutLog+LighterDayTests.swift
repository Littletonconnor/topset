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

    /// Today's press: 3 working sets at 100 and a last warm-up, 70 × 5 unless
    /// given, logged and rated.
    private func today(warmUpRpe: Double, warmUp set: (loadLb: Double, reps: Int) = (70, 5)) throws -> (
        WorkoutExercise, WorkoutSet
    ) {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        while entry.orderedSets.count < 3 { log.addSet(to: entry) }
        for set in entry.orderedSets { log.update(set, loadLb: 100, reps: 8) }
        log.addSet(to: entry, warmup: true)
        let warmUp = try #require(entry.orderedSets.last { $0.type == .warmup })
        log.update(warmUp, loadLb: set.loadLb, reps: set.reps)
        log.log(warmUp, via: .row, restSeconds: 0)
        log.rate(warmUp, rpe: warmUpRpe)
        return (entry, warmUp)
    }

    @Test("a last warm-up far heavier than usual offers 5% off, and taking it moves the working sets")
    func offered() throws {
        try history()
        let (entry, warmUp) = try today(warmUpRpe: 10)
        let day = try #require(log.lighterDay(after: warmUp))
        #expect(day.because.hasPrefix("Warm-up felt heavier than usual."))
        let change = try #require(log.take(day))
        let working = entry.orderedSets.filter { $0.type != .warmup }
        #expect(working.allSatisfy { ($0.loadLb ?? 0) < 100 })
        log.undo(change)
        #expect(working.allSatisfy { $0.loadLb == 100 })
    }

    @Test("a warm-up that felt as its e1RM predicts offers nothing")
    func asExpected() throws {
        try history()
        // e1RM about 133: 120 × 3 should feel near RPE 9.
        let (_, warmUp) = try today(warmUpRpe: 9, warmUp: (120, 3))
        #expect(log.lighterDay(after: warmUp) == nil)
    }

    @Test("4 or more reps left offers nothing, however light the warm-up")
    func openEnded() throws {
        try history()
        let (_, warmUp) = try today(warmUpRpe: 6)
        #expect(log.lighterDay(after: warmUp) == nil)
    }

    @Test("a lift still finding its weight offers nothing: its warm-up already sets the load")
    func finding() throws {
        let (_, warmUp) = try today(warmUpRpe: 10)
        #expect(log.lighterDay(after: warmUp) == nil)
    }
}
