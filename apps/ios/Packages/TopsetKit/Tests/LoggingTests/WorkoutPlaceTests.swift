import Foundation
import SwiftData
import Testing
import Training

@testable import Logging
@testable import Store

@MainActor
@Suite("Where the lifter was in a workout")
struct WorkoutPlaceTests {
    let container: ModelContainer
    let log: WorkoutLog
    let workout: Workout
    let bench: WorkoutExercise
    let plank: WorkoutExercise
    private let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        workout = log.start()
        bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        plank = log.add(try #require(Catalog.exercise("plank")), to: workout, for: nil)
        defaults = try #require(UserDefaults(suiteName: "workout-place-\(UUID().uuidString)"))
    }

    private var progress: WorkoutProgress { WorkoutProgress(workout) }

    private func place(on lift: WorkoutExercise?, hold: HoldTimer? = nil) -> WorkoutPlace {
        WorkoutPlace(workoutID: workout.id, liftID: lift?.id, lastLoggedID: progress.lastLogged?.id, hold: hold)
    }

    @Test("it is kept on the phone for its own workout, until forgotten")
    func kept() {
        let place = place(on: plank, hold: HoldTimer(setID: "set_1", tappedAt: .now, targetS: 30))
        place.keep(in: defaults)
        #expect(WorkoutPlace.kept(for: workout.id, in: defaults) == place)
        #expect(WorkoutPlace.kept(for: "wo_other", in: defaults) == nil)
        WorkoutPlace.forget(in: defaults)
        #expect(WorkoutPlace.kept(for: workout.id, in: defaults) == nil)
    }

    @Test("the workout opens on the lift that was on screen, not the first with sets left")
    func opensWhereLeft() {
        #expect(progress.opening == bench.id)
        #expect(place(on: plank).opening(in: progress) == plank.id)
    }

    @Test("a set logged since, a finished lift or one taken out opens on the next set instead")
    func opensOnNext() throws {
        let left = place(on: plank)
        let first = try #require(bench.orderedSets.first)
        log.log(first, via: .liveActivity, restSeconds: 0)
        #expect(left.opening(in: progress) == bench.id)
        for set in plank.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        #expect(place(on: plank).opening(in: progress) == bench.id)
        let gone = place(on: plank)
        log.remove(plank)
        #expect(gone.opening(in: progress) == bench.id)
    }

    @Test("a hold goes on counting while its set waits, unless it was forgotten")
    func holds() throws {
        let set = try #require(plank.orderedSets.first)
        let tapped = Date(timeIntervalSince1970: 1_000)
        let hold = HoldTimer(setID: set.id, tappedAt: tapped, targetS: 30)
        let place = place(on: plank, hold: hold)
        #expect(place.hold(in: progress, at: tapped.addingTimeInterval(45)) == hold)
        #expect(place.hold(in: progress, at: tapped.addingTimeInterval(3600)) == nil)
        log.log(set, via: .row, restSeconds: 0)
        #expect(place.hold(in: progress, at: tapped.addingTimeInterval(45)) == nil)
    }
}
