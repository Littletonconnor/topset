import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Picking the lifts and the day")
struct MaxDayPickTests {
    @Test("a lift with no hard set yet has no max, and one with one does")
    func maxes() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        #expect(MaxDayPick.read(container.mainContext, at: .now).allSatisfy { $0.maxLb == nil && $0.lift == nil })
        let date = Date.now.addingTimeInterval(-86_400)
        let workout = log.start(at: date)
        let entry = log.add(try #require(Catalog.exercise("sumo-deadlift")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 315, reps: 5)
        log.log(set, via: .row, restSeconds: 0, at: date)
        log.rate(set, rpe: 9)
        _ = log.finish(workout, at: date)
        let picks = MaxDayPick.read(container.mainContext, at: .now)
        #expect(picks.map(\.exerciseID) == ["back-squat", "barbell-bench-press", "sumo-deadlift"])
        #expect((picks[2].maxLb ?? 0) > 340)
    }

    @Test("the day starts as a Saturday with six weeks before it")
    func usualDate() {
        for ahead in 0..<7 {
            let now = ProgramBookTests.day(ahead)
            let usual = MaxDayPick.usualDate(from: now)
            #expect(Calendar.current.component(.weekday, from: usual) == 7)
            #expect((41...48).contains(MaxDayRun(day: usual, startedOn: now, lifts: []).daysOut(on: now)))
            #expect(MaxDayPick.dates(from: now).contains(usual))
        }
    }

    @Test("someone new to lifting is offered it after twelve weeks")
    func offered() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: .new)
        #expect(!MaxDayPick.isOffered(to: athlete, in: context))
        context.insert(Workout(name: "First", startedAt: .now.addingTimeInterval(-90 * 86_400)))
        #expect(MaxDayPick.isOffered(to: athlete, in: context))
        #expect(MaxDayPick.isOffered(to: nil, in: context))
    }
}
