import Contracts
import Testing
import Training

@testable import Store

@Suite("Fit check for a plan")
struct ProgramFitPlanTests {
    private let lifter = ProgramFit.Lifter(
        weekdays: ["mon"], sessionMinutes: 60, experience: .intermediate,
        constraints: [ProgramFit.Limit(area: "Left shoulder", note: "No overhead pressing")])

    private func plan(focus: [String] = []) -> ProgramSpec {
        let press = Prescription(
            slotKey: "push.1", exerciseID: "overhead-press", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe)
        let fly = Prescription(
            slotKey: "push.2", exerciseID: "cable-fly", sets: 3, reps: WireRange(min: 10, max: 15), target: .rpe)
        let day = ProgramDay(dayKey: "push", name: "Push", weekday: .mon, prescriptions: [press, fly])
        return ProgramSpec(name: "Push", goal: "strength", weeks: 6, focus: focus, days: [day])
    }

    @Test("reads the catalog, the gym and the lifter's limits and logged lifts")
    func rows() throws {
        let context = ProgramFit.Context(
            lifter: lifter, gymName: "Home gym", equipment: [.barbell, .dumbbell], logged: ["overhead-press"])
        let fit = ProgramFit(plan: plan(), context: context)
        let kit = try #require(fit.rows.first { $0.check == .kit })
        #expect(kit.status == .fix)
        #expect(kit.fix == "Swap \(Catalog.name("cable-fly"))")
        let limit = try #require(fit.rows.first { $0.check == .limit })
        #expect(limit.title == "Left shoulder")
        #expect(limit.fix == "Swap \(Catalog.name("overhead-press"))")
        #expect(fit.rows.last?.detail == "1 starts light while Topset finds the weight")
        #expect(fit.toFix == 2)
    }

    @Test("no gym set up leaves equipment out, and the plan's focus is checked")
    func noGymAndFocus() {
        let fit = ProgramFit(
            plan: plan(focus: ["side_delts"]), context: ProgramFit.Context(lifter: lifter, gymName: nil))
        #expect(!fit.rows.contains { $0.check == .kit })
        #expect(fit.rows.contains { $0.check == .focus && $0.title == "Side delts" && $0.status == .fix })
    }
}
