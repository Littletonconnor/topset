import Foundation
import SwiftData
import Testing

@testable import Logging
@testable import Store

@MainActor
@Suite("A lift often taken")
struct TakenLiftNoticeTests {
    private let container: ModelContainer
    private let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func workout(_ ids: [String]) throws -> Workout {
        let workout = log.start(name: "Legs")
        for id in ids { log.add(try #require(Catalog.exercise(id)), to: workout, for: nil) }
        return workout
    }

    @Test("the next lift that is usually free goes first, and none once a set is logged")
    func next() throws {
        let workout = try workout(["leg-press", "seated-leg-curl", "back-squat"])
        let lifts = workout.orderedExercises
        let next = { TakenLiftNotice.next(after: lifts[0], in: workout, oftenTaken: $0)?.exerciseID }
        #expect(next(["leg-press"]) == "seated-leg-curl")
        #expect(next(["leg-press", "seated-leg-curl"]) == "back-squat")
        #expect(next([]) == nil)
        #expect(TakenLiftNotice.next(after: lifts[2], in: workout, oftenTaken: ["back-squat"]) == nil)
        try #require(lifts[0].orderedSets.first).completedAt = .now
        #expect(next(["leg-press"]) == nil)
    }

    @Test("a machine can be taken; the lifter's own body can't")
    func canBeTaken() throws {
        let lifts = try workout(["leg-press", "push-up"]).orderedExercises
        #expect(TakenLiftNotice.canBeTaken(lifts[0]))
        #expect(!TakenLiftNotice.canBeTaken(lifts[1]))
    }

    @Test("names the weekday")
    func title() throws {
        let monday = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 21)))
        #expect(TakenLiftNotice.title("Leg Press", day: monday) == "Leg Press is busy on Mondays")
    }
}
