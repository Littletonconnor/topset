import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: supersets")
struct WorkoutLogSupersetTests {
    let container: ModelContainer
    let log: WorkoutLog
    let workout: Workout
    let squat: WorkoutExercise
    let press: WorkoutExercise
    let curl: WorkoutExercise
    let plank: WorkoutExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        workout = log.start()
        squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        plank = log.add(try #require(Catalog.exercise("plank")), to: workout, for: nil)
    }

    private var order: [String] { workout.orderedExercises.map(\.id) }

    /// The lifts' ids, in order. An array literal of `.id`s made the type checker weigh every `id`
    /// (the model's own and SwiftData's) in each comparison, which took seconds per test.
    private func ids(_ lifts: WorkoutExercise...) -> [String] { lifts.map { $0.id } }

    private func logAll(_ sets: [WorkoutSet]) {
        for set in sets {
            log.update(set, loadLb: 100, reps: 10)
            log.log(set, via: .row, restSeconds: 0)
        }
    }

    @Test("Superset with… pairs two lifts in order, with one rest after the round")
    func make() {
        let letter = log.arrangeSuperset([press, curl], restSeconds: 90)
        #expect(letter == "A")
        #expect(press.superset == "A" && curl.superset == "A")
        #expect(press.supersetRestSeconds == 90 && curl.supersetRestSeconds == 90)
        #expect(workout.blocks.map(\.count) == [1, 2, 1])
        #expect(press.supersetPlace == "A" && curl.supersetPlace == "B")
    }

    @Test("a partner from further down moves up beside the first lift")
    func makeGathers() {
        log.arrangeSuperset([squat, plank], restSeconds: nil)
        #expect(order == ids(squat, plank, press, curl))
        #expect(workout.blocks.map(\.count) == [2, 1, 1])
    }

    @Test("a second superset takes the next letter")
    func secondLetter() {
        log.arrangeSuperset([squat, press], restSeconds: nil)
        #expect(log.arrangeSuperset([curl, plank], restSeconds: nil) == "B")
    }

    @Test("Edit superset reorders, adds a lift for a giant set, and drops one")
    func edit() {
        log.arrangeSuperset([press, curl], restSeconds: 90)
        log.arrangeSuperset([curl, press, plank], restSeconds: 60)
        #expect(order == ids(squat, curl, press, plank))
        #expect(curl.supersetPlace == "A" && plank.supersetPlace == "C")
        #expect(plank.supersetRestSeconds == 60)
        log.arrangeSuperset([curl, plank], restSeconds: 60)
        #expect(press.superset == nil)
        #expect(order == ids(squat, curl, plank, press))
    }

    @Test("ungroup keeps the order and the logged sets, and hands back what Undo needs")
    func ungroup() throws {
        log.arrangeSuperset([press, curl], restSeconds: 90)
        logAll([try #require(press.orderedSets.first)])
        let undo = log.ungroup(curl)
        #expect(press.superset == nil && curl.superset == nil)
        #expect(order == ids(squat, press, curl, plank))
        #expect(press.sets.count(where: \.isLogged) == 1)
        #expect(undo.lifts.map(\.id) == ids(press, curl) && undo.restSeconds == 90)
        log.arrangeSuperset(undo.lifts, restSeconds: undo.restSeconds)
        #expect(curl.superset != nil && curl.supersetRestSeconds == 90)
    }

    @Test("taking a lift out of a pair ungroups it; out of three, it follows the rest")
    func takeOut() {
        log.arrangeSuperset([press, curl, plank], restSeconds: nil)
        log.takeOutOfSuperset(press)
        #expect(order == ids(squat, curl, plank, press))
        #expect(curl.superset != nil && press.superset == nil)
        log.takeOutOfSuperset(curl)
        #expect(plank.superset == nil)
    }

    @Test("Do it second trades places inside the superset")
    func moveInside() {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.moveInSuperset(press, by: 1)
        #expect(order == ids(squat, curl, press, plank))
        #expect(curl.supersetPlace == "A")
    }

    @Test("Move up and down carry the whole superset, and a lift jumps over one")
    func moveBlock() {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.move(curl, by: -1)
        #expect(order == ids(press, curl, squat, plank))
        log.move(plank, by: -1)
        #expect(order == ids(press, curl, plank, squat))
        log.move(plank, by: -1)
        #expect(order == ids(plank, press, curl, squat))
    }

    @Test("dragging places a superset before a lift, never inside another superset")
    func place() {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.place(plank, before: curl, wholeSuperset: false)
        #expect(order == ids(squat, plank, press, curl))
        log.place(press, before: squat, wholeSuperset: true)
        #expect(order == ids(press, curl, squat, plank))
        log.place(curl, before: nil, wholeSuperset: false)
        #expect(curl.superset == nil && press.superset == nil)
        #expect(order == ids(press, squat, plank, curl))
    }

    @Test("a round adds and takes off one set per lift, never a logged one")
    func rounds() throws {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.addRound(press)
        #expect(press.sets.count == 4 && curl.sets.count == 4)
        logAll(press.orderedSets)
        log.removeLastRound(curl)
        #expect(press.sets.count == 4 && curl.sets.count == 3)
        #expect(WorkoutLog.canRemoveRound(press))
    }

    @Test("sets go in rounds: A1, B1, A2, B2, with warm-ups first")
    func roundOrder() throws {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.addSet(to: press, warmup: true)
        let sets = SupersetOrder.sets(of: press.supersetLifts)
        let names = sets.map { ($0.exercise?.id == press.id ? "A" : "B") + ($0.type == .warmup ? "W" : "") }
        #expect(names == ["AW", "A", "B", "A", "B", "A", "B"])
        let first = try #require(press.orderedSets.first { $0.type != .warmup })
        #expect(SupersetOrder.roundContinues(after: first))
        logAll([first])
        let partner = try #require(curl.orderedSets.first)
        #expect(!SupersetOrder.roundContinues(after: partner))
    }
}

/// Removing, swapping and resting.
extension WorkoutLogSupersetTests {
    @Test("removing a lift from a pair leaves the other on its own")
    func removeFromPair() {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.remove(press)
        #expect(curl.superset == nil)
        #expect(workout.blocks.count == 3)
    }

    @Test("Remove both lifts takes the superset out of the workout")
    func removeBoth() {
        log.arrangeSuperset([press, curl], restSeconds: nil)
        log.removeSuperset(press)
        #expect(order == ids(squat, plank))
    }

    @Test("a swapped lift keeps its place in the superset")
    func swapKeepsSuperset() throws {
        log.arrangeSuperset([press, curl], restSeconds: 90)
        let hack = try #require(Catalog.exercise("hack-squat"))
        let added = try #require(log.swap(press, for: hack, athlete: nil))
        #expect(added.superset == curl.superset && added.supersetRestSeconds == 90)
        #expect(added.supersetPlace == "A")
    }

    @Test("the rest after the round can change")
    func rest() {
        log.arrangeSuperset([press, curl], restSeconds: 90)
        log.setSupersetRest(curl, seconds: 120)
        #expect(press.supersetRestSeconds == 120)
    }
}
