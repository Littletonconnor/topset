import Contracts
import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Building a program: fill these days for me")
struct PlanDraftFillTests {
    @Test("empty days take the ready-made week's lifts; a day with lifts and a typed name stay")
    func fill() throws {
        let draft = PlanDraft.blank(goal: .muscle, experience: .intermediate) { _ in nil }
        let first = try #require(draft.plan.days.first?.dayKey)
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        draft.add([bench], to: first)
        draft.rename(draft.plan.days[1].dayKey, to: "Leg day")
        let ready = try #require(ReadyProgram.make(draft.fillWant, for: draft.fillInput(nil)))
        draft.fillEmptyDays(from: ready.plan)
        #expect(!draft.hasEmptyDays)
        #expect(draft.plan.days[0].prescriptions.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(draft.plan.days[1].name == "Leg day")
        let keys = draft.plan.days.flatMap { $0.prescriptions.map(\.slotKey) }
        #expect(Set(keys).count == keys.count)
    }
}
