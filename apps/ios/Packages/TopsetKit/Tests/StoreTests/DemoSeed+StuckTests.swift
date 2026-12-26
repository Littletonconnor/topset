import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Demo seed: stuck")
struct DemoSeedStuckTests {
    @Test("stuck has one thing to fix: a bench that needs more chest sets, with everything else ruled out")
    func stuckNeedsMoreSets() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        DemoSeed.apply("stuck", to: context)
        let defaults = try #require(UserDefaults(suiteName: "stuck-\(UUID().uuidString)"))
        let advice = try #require(CheckInBuilder(context: context, defaults: defaults).due()?.advice)
        #expect(advice.answer.kind == .moreSets)
        #expect(advice.answer.group == .chest)
        #expect(CoachText.cleared(advice.answer).map(\.title) == ["Effort", "Rest", "Weight"])
        #expect(CoachText.button(advice) == "Add to Upper A")
        #expect(advice.answer.from == 6)
    }

    @Test("sore has the bench on hold with an easier press in the program, and asks today")
    func soreAsksToday() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let defaults = try #require(UserDefaults(suiteName: "sore-\(UUID().uuidString)"))
        DemoSeed.apply("sore", to: context, defaults: defaults)
        let due = try #require(SoreLift.due(defaults))
        #expect(due.id == "barbell-bench-press")
        let lifts = ProgramBook(context: context).activeProgram()?.current?.plan.days.flatMap(\.prescriptions) ?? []
        #expect(lifts.contains { $0.exerciseID == due.insteadID })
        #expect(!lifts.contains { $0.exerciseID == due.id })
    }
}
