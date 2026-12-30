import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("What an empty workout offers")
struct LiftChoicesTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Finishes a workout of these lifts, 3 sets of 8 at `loadLb` each.
    private func train(_ ids: [String], loadLb: Double = 100, daysAgo: Double) throws {
        let date = Date.now.addingTimeInterval(-daysAgo * 86_400)
        let workout = log.start(at: date)
        for id in ids {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: loadLb, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
        }
        _ = log.finish(workout, at: date.addingTimeInterval(3600))
    }

    @Test("a first workout offers good first lifts, with no numbers")
    func firstWorkout() {
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.isEmpty)
        #expect(choices.starters.map(\.id) == Array(LiftChoices.starterIDs.prefix(LiftChoices.most)))
        #expect(choices.starters.allSatisfy { $0.figure == nil })
    }

    @Test("every starter is in the catalog")
    func startersExist() {
        #expect(LiftChoices.starterIDs.compactMap { Catalog.exercise($0)?.id } == LiftChoices.starterIDs)
    }

    @Test("the lifts done most come first, and yesterday's go last")
    func order() throws {
        let now = Date.now
        let day = { (ago: Double) in now.addingTimeInterval(-ago * 86_400) }
        let order = LiftChoices.order(
            ["squat": 8, "bench": 6, "row": 6, "curl": 2],
            last: ["squat": day(0), "bench": day(4), "row": day(3), "curl": day(5)],
            on: now)
        #expect(order == ["bench", "row", "curl", "squat"])
    }

    @Test("few lifts of their own, and starters fill the page without naming one twice")
    func fewLifts() throws {
        try train(["back-squat"], daysAgo: 3)
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.map(\.id) == ["back-squat"])
        #expect(choices.starters.count == LiftChoices.most - 1)
        #expect(!choices.starters.contains { $0.id == "back-squat" })
    }

    @Test("enough of their own, and only those show")
    func ownLifts() throws {
        try train(["back-squat", "barbell-row", "lat-pulldown", "barbell-curl"], daysAgo: 3)
        let choices = log.liftChoices(for: nil)
        #expect(choices.own.count == 4)
        #expect(choices.starters.isEmpty)
    }

    @Test("a lift older than eight weeks is not one they do now")
    func oldLift() throws {
        try train(["back-squat"], daysAgo: 70)
        #expect(log.liftChoices(for: nil).own.isEmpty)
    }

    @Test("a lift taken out of the gym isn't offered")
    func removedLift() throws {
        try train(["back-squat"], daysAgo: 3)
        let profile = Profile(context: container.mainContext)
        let gym = profile.defaultGym(of: profile.create(name: "Sam", account: .none))
        gym.lifts.remove(["back-squat"])
        #expect(log.liftChoices(for: nil).own.isEmpty)
        #expect(!log.liftChoices(for: nil).starters.contains { $0.id == "back-squat" })
    }

    @Test(
        "the row says the set the lift then opens on",
        arguments: ["barbell-bench-press", "pull-up", "plank", "lat-pulldown", "dumbbell-curl"])
    func figure(_ id: String) throws {
        let exercise = try #require(Catalog.exercise(id))
        try train([id], daysAgo: 4)
        let shown = try #require(log.liftChoices(for: nil).own.first?.figure)
        let entry = log.add(exercise, to: log.start(), for: nil)
        let first = try #require(entry.orderedSets.first { $0.type.isWork })
        #expect(shown == entry.columns.figure(of: first.input, namesUnit: true))
    }
}
