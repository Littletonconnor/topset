import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Workout log: lifts known when it opened")
struct WorkoutLogKnownLiftsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Three earlier overhead press sessions, then today's workout with the press in it.
    private func today() throws -> WorkoutExercise {
        let press = try #require(Catalog.exercise("overhead-press"))
        for weeksAgo in [3, 2, 1] {
            let date = Date.now.addingTimeInterval(-Double(weeksAgo) * 7 * 86_400)
            let workout = log.start(at: date)
            let entry = log.add(press, to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: 100, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
        return log.add(press, to: log.start(), for: nil)
    }

    @Test("what a tap reads is what the history says, before and after the workout opens")
    func same() throws {
        let entry = try today()
        let read = try #require(log.calibration(of: entry, offset: .unlearned))
        #expect(log.knownCalibration(of: entry, offset: .unlearned)?.e1rmLb == read.e1rmLb)
        let unsure = log.unsureLifts(in: try #require(entry.workout))
        let known = try #require(log.knownCalibration(of: entry, offset: .unlearned))
        #expect(known.e1rmLb == read.e1rmLb)
        #expect(known.state == read.state)
        #expect(log.isUnsure(of: entry) == (unsure["overhead-press"] != nil))
    }

    @Test("a lift that joined since, and another workout's, are read from history")
    func others() throws {
        let entry = try today()
        let workout = try #require(entry.workout)
        _ = log.unsureLifts(in: workout)
        let joined = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        #expect(log.isUnsure(of: joined))
        log.discard(workout)
        let later = log.add(
            try #require(Catalog.exercise("back-squat")), to: log.start(at: .now.addingTimeInterval(60)), for: nil)
        #expect(log.isUnsure(of: later))
    }

    @Test("finishing or correcting another workout leaves this one's lifts known, so a tap reads no history")
    func staysKnown() throws {
        let entry = try today()
        let workout = try #require(entry.workout)
        _ = log.ratingOffset(before: workout.startedAt)
        _ = log.unsureLifts(in: workout)
        _ = log.ratingOffset(before: workout.startedAt.addingTimeInterval(-86_400))
        let first = try #require(entry.orderedSets.first)
        let read = log.asOne { log in
            log.log(first, via: .row, restSeconds: 0)
            _ = log.isUnsure(of: entry)
            return log.gathering?.liftsRead
        }
        #expect(read == 0)
    }

    @Test("a lift nobody asked about yet is read once, not on every set")
    func readOnce() throws {
        let entry = try today()
        let read = log.asOne { log in
            _ = log.isUnsure(of: entry)
            _ = log.isUnsure(of: entry)
            return log.gathering?.liftsRead
        }
        #expect(read == 1)
    }
}
