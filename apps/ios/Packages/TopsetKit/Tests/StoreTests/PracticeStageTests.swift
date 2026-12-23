import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The guide's practice database")
struct PracticeStageTests {
    private let real: ModelContainer
    private let lifter: Athlete

    init() throws {
        real = try TopsetStore.makeContainer(inMemory: true)
        lifter = Profile(context: real.mainContext).create(
            name: "Sam", account: .none, goal: .strength, experience: .intermediate)
    }

    @Test("today's workout opens on three bench sets with a weight and reps filled in")
    func workout() async throws {
        let stage = try #require(await PracticeStage.make(.workout, like: lifter))
        let bench = try #require(stage.mainLift)
        #expect(bench.orderedSets.count == 3)
        #expect(bench.orderedSets.allSatisfy { !$0.isLogged && $0.type == .working && $0.reps == 10 })
        #expect(bench.orderedSets.first?.loadLb == 135)
        #expect(stage.athlete.isPracticing)
        #expect(!lifter.isPracticing)
    }

    @Test("a finished workout sends the bench up next time")
    func finished() async throws {
        let stage = try #require(await PracticeStage.make(.finished, like: lifter))
        let next = try #require(stage.nextTime)
        #expect(next.change > 0)
        #expect(stage.workout?.endedAt != nil)
    }

    @Test("a swap is seen in the bench's place, and only once it's swapped")
    func swap() async throws {
        let stage = try #require(await PracticeStage.make(.swap, like: lifter))
        #expect(stage.swappedLift == nil)
        #expect(!stage.programChanged)
        let bench = try #require(stage.mainLift)
        let dumbbell = try #require(Catalog.exercise("dumbbell-bench-press"))
        _ = WorkoutLog(context: stage.container.mainContext).swap(bench, for: dumbbell, athlete: stage.athlete)
        #expect(stage.swappedLift?.exerciseID == "dumbbell-bench-press")
    }

    @Test("the AI's draft waits for an answer")
    func draft() async throws {
        let stage = try #require(await PracticeStage.make(.draft(author: "Claude"), like: lifter))
        #expect(stage.isDraftOpen)
        #expect(stage.draftID != nil)
        let proposal = try #require(
            stage.container.mainContext.fetch(ProgramQuery.pendingProposals()).first)
        #expect(proposal.authorName == "Claude")
        ProgramBook(context: stage.container.mainContext).reject(proposal, note: nil)
        #expect(!stage.isDraftOpen)
    }

    @Test("nothing done in a practice reaches the lifter's own training or the server's queue")
    func staysOut() async throws {
        let scenes: [PracticeStage.Scene] = [.workout, .finished, .swap, .friends, .draft(author: "Claude")]
        for scene in scenes {
            let stage = try #require(await PracticeStage.make(scene, like: lifter))
            if let set = stage.mainLift?.orderedSets.first(where: { !$0.isLogged }) {
                WorkoutLog(context: stage.container.mainContext).log(set, via: .row, restSeconds: 180)
            }
        }
        let context = real.mainContext
        #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Proposal>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Athlete>()) == 1)
    }
}
