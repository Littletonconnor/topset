import Contracts
import Testing
import Training

@testable import Store

@Suite("Fit check: the button that fixes a row")
struct ProgramFitRepairTests {
    private func plan(on weekday: Weekday = .mon, sets: Int = 3, _ exercises: [String]) -> ProgramSpec {
        let items = exercises.enumerated().map { index, id in
            Prescription(
                slotKey: "push.\(index + 1)", exerciseID: id, sets: sets, reps: WireRange(min: 8, max: 10),
                target: .rpe)
        }
        let day = ProgramDay(dayKey: "push", name: "Push", weekday: weekday, prescriptions: items)
        return ProgramSpec(name: "Push", goal: "muscle", weeks: 6, days: [day])
    }

    private func context(
        minutes: Int? = nil, limits: [ProgramFit.Limit] = [], kit: Set<String>? = nil
    ) -> ProgramFit.Context {
        ProgramFit.Context(
            lifter: .init(weekdays: ["mon"], sessionMinutes: minutes, experience: .intermediate, constraints: limits),
            gymName: kit.map { _ in "Home" }, kit: kit ?? [])
    }

    private func finding(_ check: ProgramFit.Check, _ plan: ProgramSpec, _ context: ProgramFit.Context) throws
        -> ProgramFit.Finding
    {
        try #require(ProgramFit.findings(plan, context: context).first { $0.row.check == check })
    }

    @Test("a day off the lifter's week moves to one of their days")
    func moves() throws {
        let finding = try finding(.days, plan(on: .tue, ["barbell-bench-press"]), context())
        guard case .plan(let fixed)? = finding.repair else {
            Issue.record("no repair")
            return
        }
        #expect(fixed.days.first?.weekday == .mon)
        #expect(try self.finding(.days, fixed, context()).row.status == .ok)
    }

    @Test("a long day loses sets from its biggest lifts, and none of them its last")
    func trims() throws {
        let long = plan(sets: 5, ["barbell-bench-press", "cable-fly", "overhead-press"])
        let finding = try finding(.time, long, context(minutes: 30))
        guard case .plan(let fixed)? = finding.repair else {
            Issue.record("no repair")
            return
        }
        let sets = fixed.days[0].prescriptions.map(\.sets)
        #expect(sets.reduce(0, +) < 15)
        #expect(sets.allSatisfy { $0 >= 1 })
    }

    @Test("a lift a limit rules out swaps for one it allows")
    func swaps() throws {
        let limits = [ProgramFit.Limit(area: "Left shoulder", note: "No overhead pressing")]
        let finding = try finding(.limit, plan(["overhead-press"]), context(limits: limits))
        guard case .swap(let slot, let id)? = finding.repair else {
            Issue.record("no repair")
            return
        }
        #expect(slot == "push.1")
        #expect(Catalog.exercise(id)?.movementPattern != "vertical_push")
    }

    @Test("which day to drop is the lifter's call, so it has no button")
    func noButton() throws {
        var two = plan(["barbell-bench-press"])
        two.days.append(ProgramDay(dayKey: "pull", name: "Pull", weekday: .tue, prescriptions: []))
        let finding = try finding(.days, two, context())
        #expect(finding.row.fix == "Drop a day")
        #expect(finding.repair == nil)
    }
}
