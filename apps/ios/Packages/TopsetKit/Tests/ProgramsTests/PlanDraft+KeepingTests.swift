import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Programs

@MainActor
@Suite("Keeping a program draft")
struct PlanDraftKeepingTests {
    private let defaults: UserDefaults
    private let bench: CatalogExercise

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "keeping-\(UUID().uuidString)"))
        bench = try #require(Catalog.exercise("barbell-bench-press"))
    }

    private func blank() -> PlanDraft {
        PlanDraft.blank(goal: .muscle, experience: .intermediate, startingLoad: { _ in nil })
    }

    private func editing(_ plan: ProgramSpec, fromWeek: Int = 1) -> PlanDraft {
        PlanDraft(
            plan: plan, original: plan, fromWeek: fromWeek, experience: .intermediate, startingLoad: { _ in nil })
    }

    @Test("a program half built when the app ends is there again, with its lifts and a name")
    func halfBuilt() throws {
        let draft = blank()
        draft.keep(as: "new_1", in: defaults)
        #expect(KeptPlan.kept("new_1", in: defaults) == nil)
        draft.add([bench], to: draft.plan.days[0].dayKey)
        draft.keep(as: "new_1", in: defaults)
        let kept = try #require(KeptPlan.kept("new_1", in: defaults))
        #expect(kept.plan.days == draft.plan.days)
        #expect(kept.plan.name == "8-week muscle")
        #expect(ProgramsScreen.left(in: kept.plan) == "Draft · 1 of 4 days filled")
    }

    @Test("a ready-made program only looked at is not kept, and one gone on with always is")
    func onlyChanged() {
        let built = blank()
        built.add([bench], to: built.plan.days[0].dayKey)
        let looked = PlanDraft(
            plan: built.plan, original: nil, experience: .intermediate, startingLoad: { _ in nil })
        #expect(!looked.isWorthKeeping)
        let continued = PlanDraft(
            plan: built.plan, original: nil, isContinued: true, experience: .intermediate, startingLoad: { _ in nil })
        #expect(continued.isWorthKeeping)
        #expect(!continued.hasNewWork)
    }

    @Test("unsaved edits come back in the editor, from this week at the earliest, and go once undone")
    func edits() {
        let plan = blank().plan
        let draft = editing(plan, fromWeek: 2)
        draft.add([bench], to: plan.days[0].dayKey)
        draft.keep(as: "prg_1", in: defaults)
        let opened = editing(plan, fromWeek: 3)
        opened.takeBack("prg_1", currentWeek: 3, in: defaults)
        #expect(opened.plan == draft.plan)
        #expect(opened.fromWeek == 3)
        #expect(!opened.changes.isEmpty)
        opened.plan = plan
        opened.keep(as: "prg_1", in: defaults)
        #expect(KeptPlan.kept("prg_1", in: defaults) == nil)
    }

    @Test("edits to a program that changed since are dropped, so saving can't undo the change")
    func changedSince() {
        let plan = blank().plan
        let draft = editing(plan)
        draft.add([bench], to: plan.days[0].dayKey)
        draft.keep(as: "prg_1", in: defaults)
        var newer = plan
        newer.weeks = 10
        let opened = editing(newer)
        opened.takeBack("prg_1", in: defaults)
        #expect(opened.plan == newer)
        #expect(KeptPlan.kept("prg_1", in: defaults) == nil)
    }
}
