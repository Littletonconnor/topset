import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Programs

@MainActor
@Suite("Unfinished programs")
struct KeptPlanTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "kept-plans-\(UUID().uuidString)"))
    }

    private var rows: [KeptPlan] { KeptPlan.newPrograms(in: defaults.data(forKey: KeptPlan.key)) }

    private func plan(_ name: String) -> ProgramSpec {
        let draft = PlanDraft.blank(goal: .muscle, experience: .intermediate, startingLoad: { _ in nil })
        draft.plan.name = name
        return draft.plan
    }

    @Test("each new program is kept on its own, by name, until it is forgotten")
    func newPrograms() {
        KeptPlan(id: "new_2", plan: plan("Winter"), original: nil, fromWeek: 1).keep(in: defaults)
        KeptPlan(id: "new_1", plan: plan("Arms"), original: nil, fromWeek: 1).keep(in: defaults)
        #expect(rows.map(\.plan.name) == ["Arms", "Winter"])
        KeptPlan(id: "new_1", plan: plan("Bigger arms"), original: nil, fromWeek: 1).keep(in: defaults)
        #expect(rows.map(\.plan.name) == ["Bigger arms", "Winter"])
        KeptPlan.forget("new_1", in: defaults)
        #expect(rows.map(\.id) == ["new_2"])
    }

    @Test("edits to a program are kept for its editor and never listed as a new one")
    func edits() {
        let kept = KeptPlan(id: "prg_1", plan: plan("Summer"), original: plan("Winter"), fromWeek: 3)
        kept.keep(in: defaults)
        #expect(rows.isEmpty)
        #expect(KeptPlan.kept("prg_1", in: defaults) == kept)
        KeptPlan.forgetAll(in: defaults)
        #expect(KeptPlan.kept("prg_1", in: defaults) == nil)
    }
}
