import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Sets that went without a rating")
struct MissingRatingsTests {
    let container: ModelContainer
    let log: WorkoutLog
    let athlete: Athlete
    let workout: Workout

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        athlete = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .muscle, experience: .intermediate)
        workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: athlete)
        log.addSet(to: bench, warmup: true)
        for set in bench.orderedSets {
            log.update(set, loadLb: 135, reps: 8)
            log.log(set, via: .row, restSeconds: 0)
        }
    }

    private var working: [WorkoutSet] {
        workout.orderedExercises.flatMap(\.orderedSets).filter { $0.type == .working }
    }

    @Test("logged working sets with no rating, never a warm-up")
    func unrated() throws {
        #expect(MissingRatings.sets(in: workout, athlete: athlete).map(\.id) == working.map(\.id))
        log.rate(try #require(working.first), rpe: 8)
        #expect(MissingRatings.sets(in: workout, athlete: athlete).map(\.id) == working.dropFirst().map(\.id))
    }

    @Test("none for a lifter who is never asked, nor for a max day's attempts")
    func neverAsked() {
        #expect(
            MissingRatings.sets(in: workout, athlete: athlete, attempts: ["barbell-bench-press"]).isEmpty)
        athlete.preferences?.rpePrompt = .never
        #expect(MissingRatings.sets(in: workout, athlete: athlete).isEmpty)
        #expect(EffortScale.planned(for: athlete) == nil)
    }

    @Test("the row counts the sets, and says what a rating changes only when it can")
    func words() throws {
        #expect(MissingRatings.title(1, effort: .rpe) == "Add RPE to 1 set")
        #expect(MissingRatings.title(2, effort: .repsLeft) == "Add reps left to 2 sets")
        #expect(MissingRatings.why(for: athlete) == "Rated sets make your next weights fit better.")
        athlete.preferences?.progression = .fixed
        #expect(MissingRatings.why(for: athlete) == nil)
        #expect(MissingRatings.place(of: try #require(working.last)) == "Set \(working.count)")
    }
}
