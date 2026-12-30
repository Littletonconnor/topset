import Foundation
import Store
import SwiftData
import Testing

@testable import Logging

@MainActor
@Suite("HIIT rounds")
struct LiveWorkoutScreenRoundsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func started(_ ids: [String] = ["goblet-squat", "burpee"], rounds: Int = 2) throws -> Workout {
        let moves = ids.map { HIITMove(exerciseID: $0, name: $0, loadLb: $0 == "burpee" ? nil : 35) }
        return try #require(log.start(HIITPlan(moves: moves, rounds: rounds)))
    }

    @Test("a short rest between moves, a longer one after the round, and none after the last")
    func rests() throws {
        let workout = try started()
        var rests: [Int] = []
        while let set = WorkoutProgress(workout).current {
            rests.append(RestPolicy.seconds(after: set, athlete: nil))
            #expect(!RestPolicy.asksForRPE(after: set, athlete: nil))
            log.log(set, via: .row, restSeconds: 0)
        }
        #expect(rests == [15, 60, 15, 0])
    }

    @Test("the moves go round in turn, each on a page of its own")
    func order() throws {
        let workout = try started()
        #expect(ExerciseRow.rows(WorkoutProgress(workout).blocks).map(\.entries.count) == [1, 1])
        var order: [String?] = []
        while let set = WorkoutProgress(workout).current {
            order.append(set.exercise?.exerciseID)
            log.log(set, via: .row, restSeconds: 0)
        }
        #expect(order == ["goblet-squat", "burpee", "goblet-squat", "burpee"])
    }

    @Test("the clock after a rest needs no lead-in")
    func clock() {
        let start = Date(timeIntervalSince1970: 1_000)
        let timer = HoldTimer(setID: "set_1", startsAt: start, targetS: 40)
        #expect(timer.countdown(at: start) == nil)
        #expect(timer.reachesTargetAt == start.addingTimeInterval(40))
    }

    @Test("the menu says the rounds and the rest between them")
    func summary() {
        let move = HIITMove(exerciseID: "burpee", name: "Burpee")
        #expect(RoundsMenu.summary(HIITPlan(moves: [move, move])) == "3 rounds, 15 s rest")
        #expect(RoundsMenu.summary(HIITPlan(moves: [move, move], rounds: 1, moveRest: 0)) == "1 round, no rest")
        #expect(RoundsMenu.summary(HIITPlan(moves: [move])) == "3 rounds, 60 s rest")
    }

    @Test("the same move picked twice is in the workout twice, and an edit changes the one tapped")
    func twice() {
        let squat = HIITMove(exerciseID: "goblet-squat", name: "Goblet Squat")
        var plan = HIITPlan()
        plan.put(MovePick(squat).move)
        plan.put(MovePick(squat).move)
        #expect(plan.moves.count == 2)
        plan.put(MovePick(plan.moves[0], isEdit: true).move)
        #expect(plan.moves.count == 2)
    }

    @Test("a typed name makes an exercise only once the move is added")
    func newMove() throws {
        let pick = MovePick(newName: "Zorbles")
        let before = Catalog.customExercises.count
        #expect(pick.exercise?.name == "Zorbles" && Catalog.customExercises.count == before)
        let ready = pick.ready(pick.move, in: container.mainContext)
        #expect(Catalog.exercise(ready.exerciseID)?.name == "Zorbles")
    }
}
