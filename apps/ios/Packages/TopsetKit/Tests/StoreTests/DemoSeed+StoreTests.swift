import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("App Store demo lifter")
struct DemoSeedStoreTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private var context: ModelContext { container.mainContext }

    /// 9 am on a day of one week in December: 0 is Monday, 6 Sunday.
    private func day(_ offset: Int) throws -> Date {
        try #require(Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 21 + offset, hour: 9)))
    }

    /// Monday, and the two days that move the week: each lifter takes seconds to log.
    @Test("every day planned before today is done and today's is next", arguments: [0, 2, 6])
    func nothingMissed(_ offset: Int) throws {
        DemoSeed.apply("store", to: context, now: try day(offset))
        let planned = DemoSeed.trainingDays(including: offset)
        #expect(planned.contains(offset))
        let monday = try day(0).addingTimeInterval(-9 * 3600)
        let done = try context.fetch(FetchDescriptor<Workout>())
        #expect(done.allSatisfy { $0.status == .completed })
        #expect(done.count == 13 * 4 + planned.filter { $0 < offset }.count)
        #expect(done.filter { $0.startedAt >= monday }.count == planned.filter { $0 < offset }.count)
    }

    @Test("the bench press climbs through both blocks")
    func benchClimbs() throws {
        DemoSeed.apply("store", to: context, now: try day(1))
        let bench = try context.fetch(FetchDescriptor<WorkoutExercise>())
            .filter { $0.exerciseID == "barbell-bench-press" && $0.workout?.deload == false }
            .sorted { ($0.workout?.startedAt ?? .distantPast) < ($1.workout?.startedAt ?? .distantPast) }
        let loads = bench.compactMap { $0.orderedSets.last?.loadLb }
        #expect(loads.first == 190)
        let latest = try #require(loads.last)
        #expect(latest >= 210)
        #expect(loads == loads.sorted())
    }

    @Test("Claude's draft passes the fit check")
    func draftFits() throws {
        DemoSeed.apply("store", to: context, now: try day(1))
        let draft = try #require(try context.fetch(ProgramQuery.pendingProposals()).first?.record)
        guard case .newProgram(let plan) = draft.payload else {
            Issue.record("the draft isn't a new program")
            return
        }
        #expect(ProgramFit.check(plan, in: context).toFix == 0)
    }

    @Test("store-workout has two working sets logged, a third filled in and rest running")
    func workoutIsRunning() throws {
        let now = try day(1)
        DemoSeed.apply("store-workout", to: context, now: now)
        let workout = try #require(WorkoutLog(context: context).activeWorkout())
        #expect(Profile(context: context).current()?.preferences?.notifyRestDone == false)
        let sets = try #require(workout.orderedExercises.first).orderedSets
        let warmupsLogged = sets.filter { $0.type == .warmup }.allSatisfy(\.isLogged)
        #expect(warmupsLogged)
        let working = sets.filter { $0.type == .working }
        #expect(working.filter(\.isLogged).count == 2)
        #expect(working.first { !$0.isLogged }?.loadLb != nil)
        let restEnds = try #require(workout.restEndsAt)
        #expect(restEnds > now)
    }
}
