import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The gym as a catalog lift meets it")
struct GymInputLiftTests {
    let container: ModelContainer
    let log: WorkoutLog
    let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        athlete = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .muscle, experience: .intermediate)
    }

    private func train(_ exercise: CatalogExercise, _ loads: [Double], daysAgo: Int = 0) throws {
        let date = Date.now.addingTimeInterval(-Double(daysAgo) * 86_400)
        let workout = log.start(at: date)
        let entry = log.add(exercise, to: workout, for: athlete)
        for set in entry.orderedSets where !set.type.isWork { log.delete(set) }
        while entry.orderedSets.count < loads.count { log.addSet(to: entry) }
        for set in entry.orderedSets.dropFirst(loads.count) { log.delete(set) }
        for (set, load) in zip(entry.orderedSets, loads) {
            log.update(set, loadLb: load, reps: 10)
            log.log(set, via: .row, restSeconds: 0, at: date)
        }
        _ = log.finish(workout, at: date)
    }

    @Test(
        "a light weight on a curl bar, a landmine or a trap bar opens as it was done, never at 45 lb",
        arguments: [("ez-bar-curl", 30.0), ("landmine-press", 25.0), ("trap-bar-shrug", 35.0)])
    func opens(_ id: String, _ load: Double) throws {
        let exercise = try #require(Catalog.exercise(id))
        try train(exercise, [load, load, load], daysAgo: 2)
        let next = log.add(exercise, to: log.start(), for: athlete)
        let opened = try #require(next.targetLoadLb)
        #expect(opened >= load && opened < 45)
    }

    @Test("a straight bar still never loads under its own weight")
    func straightBar() throws {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let gym = Profile(context: container.mainContext).gym.forLift(bench)
        #expect(gym.barLb == 45)
        #expect(Loads.snap(30, loadingType: .barbell, gym: gym) == 45)
    }

    @Test("a stack's steps are learned from the lifter's own sets, for that lift alone")
    func stack() throws {
        let pulldown = try #require(Catalog.exercise("lat-pulldown"))
        try train(pulldown, [70, 85, 100], daysAgo: 6)
        try train(pulldown, [85, 100, 115], daysAgo: 4)
        #expect(Profile(context: container.mainContext).gym.stacks == nil)
        try train(pulldown, [85, 100, 115], daysAgo: 2)
        let gym = Profile(context: container.mainContext).gym
        #expect(Loads.snap(105, loadingType: .cable, gym: gym.forLift(pulldown)) == 100)
        #expect(Loads.snap(105, loadingType: .cable, gym: gym.forLift(Catalog.exercise("cable-curl"))) == 105)
    }

    @Test("asking twice is asking once")
    func twice() throws {
        let curl = try #require(Catalog.exercise("ez-bar-curl"))
        let once = GymInput.standard.forLift(curl)
        #expect(once.forLift(curl) == once)
    }

    @Test("a lift's first weight in a program is its own bar")
    func starting() {
        let gym = GymInput.standard
        #expect(gym.startingLb(Catalog.exercise("barbell-bench-press"), unit: .pounds) == 45)
        #expect(gym.startingLb(Catalog.exercise("ez-bar-curl"), unit: .pounds) == 25)
    }
}
