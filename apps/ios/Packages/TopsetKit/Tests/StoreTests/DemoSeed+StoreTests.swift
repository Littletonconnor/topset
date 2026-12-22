import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("App Store demo lifter")
struct DemoSeedStoreTests {
    @Test("the four training days always include today", arguments: 0..<7)
    func trainsToday(_ today: Int) {
        let days = DemoSeed.trainingDays(including: today)
        #expect(days.contains(today))
        #expect(days.count == 4)
        #expect(days == Set(days).sorted())
    }

    /// One test, because the lifter's 13 weeks take the app a while to log.
    @Test("13 weeks with nothing missed, bench climbing, a draft that fits and today's workout under way")
    func storeWorkout() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        // 9 am on a Tuesday.
        let now = try #require(Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 9)))
        DemoSeed.apply("store-workout", to: context, now: now)

        // Four days in each of 13 weeks, and this Monday.
        let done = try context.fetch(FetchDescriptor<Workout>()).filter { $0.status == .completed }
        #expect(done.count == 13 * 4 + 1)

        let bench = done.filter { !$0.deload }.sorted { $0.startedAt < $1.startedAt }
            .flatMap(\.orderedExercises).filter { $0.exerciseID == "barbell-bench-press" }
        let loads = bench.compactMap { $0.orderedSets.last?.loadLb }
        #expect(loads.first == 190)
        let latest = try #require(loads.last)
        #expect(latest >= 210)
        #expect(loads == loads.sorted())

        let draft = try #require(try context.fetch(ProgramQuery.pendingProposals()).first?.record)
        guard case .newProgram(let plan) = draft.payload else {
            Issue.record("the draft isn't a new program")
            return
        }
        #expect(ProgramFit.check(plan, in: context).toFix == 0)

        let workout = try #require(WorkoutLog(context: context).activeWorkout())
        let sets = try #require(workout.orderedExercises.first).orderedSets
        let warmupsLogged = sets.filter { $0.type == .warmup }.allSatisfy(\.isLogged)
        #expect(warmupsLogged)
        let working = sets.filter { $0.type == .working }
        #expect(working.filter(\.isLogged).count == 2)
        #expect(working.first { !$0.isLogged }?.loadLb != nil)
        let restEnds = try #require(workout.restEndsAt)
        #expect(restEnds > now)
        // On, the rest would ask to send notifications over the photo.
        #expect(Profile(context: context).current()?.preferences?.notifyRestDone == false)
    }
}
