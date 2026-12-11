import Contracts
import Store
import Testing
import Training

@testable import Programs

@Suite("Plan draft")
struct PlanDraftTests {
    func blank() -> PlanDraft {
        PlanDraft.blank(
            goal: .muscle, experience: .intermediate, startingLoad: { $0 == "barbell-bench-press" ? 185 : nil })
    }

    @Test("a new plan starts with four named days on the chosen weekdays")
    func blankPlan() {
        let draft = blank()
        #expect(draft.plan.days.map(\.name) == ["Upper A", "Lower A", "Upper B", "Lower B"])
        #expect(draft.weekdays == [.mon, .wed, .thu, .sat])
        #expect(!draft.isComplete)
    }

    @Test("fewer weekdays drop empty days first and keep exercises")
    func weekdays() throws {
        let draft = blank()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let lower = draft.plan.days[1].dayKey
        draft.add([bench], to: lower)
        draft.setWeekdays([.tue, .fri])
        #expect(draft.plan.days.count == 2)
        #expect(draft.plan.days.contains { $0.dayKey == lower && $0.weekday == .fri })
    }

    @Test("an added exercise gets the goal's range, the default rest and its last load")
    func adds() throws {
        let draft = blank()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let day = draft.plan.days[0].dayKey
        draft.add([bench], to: day)
        let added = try #require(draft.plan.days[0].prescriptions.first)
        #expect(added.slotKey == "\(day).1")
        #expect(added.reps == WireRange(min: 6, max: 10))
        #expect(added.target == .load(lb: 185))
        #expect(added.restSeconds == 150)
    }

    @Test("edits to a saved plan are counted, and undone edits are not")
    func counts() throws {
        let plan = ProgramSpec(
            name: "Upper/Lower", goal: "muscle", weeks: 8,
            days: [
                ProgramDay(
                    dayKey: "push-a", name: "Push A", weekday: .wed,
                    prescriptions: [
                        Prescription(
                            slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3,
                            reps: WireRange(min: 6, max: 8), target: .load(lb: 185)),
                        Prescription(
                            slotKey: "push-a.2", exerciseID: "cable-fly", sets: 3, reps: WireRange(min: 12, max: 15),
                            target: .rpe),
                    ])
            ])
        let draft = PlanDraft(plan: plan, original: plan, experience: .intermediate, startingLoad: { _ in nil })
        draft.remove("push-a.2")
        draft.plan.weeks = 10
        #expect(draft.changes.count == 2)
        draft.plan.weeks = 8
        #expect(draft.changes.count == 1)
    }

    @Test("each edit regroups the changes by place and moves only the muscles it touched")
    func derived() throws {
        let plan = ProgramSpec(
            name: "Push", goal: "muscle", weeks: 8,
            days: [
                ProgramDay(
                    dayKey: "push-a", name: "Push A", weekday: .wed,
                    prescriptions: [
                        Prescription(
                            slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3,
                            reps: WireRange(min: 6, max: 8), target: .load(lb: 185))
                    ])
            ])
        let draft = PlanDraft(plan: plan, original: plan, experience: .intermediate, startingLoad: { _ in nil })
        #expect(draft.changeGroups.isEmpty)
        #expect(draft.volumeChanges.isEmpty)
        #expect(!draft.volume.isEmpty)
        var bench = try #require(draft.plan.days.first?.prescriptions.first)
        bench.sets = 5
        draft.update(bench)
        #expect(draft.changeGroups.map(\.location) == ["Push A"])
        #expect(draft.volumeChanges.contains { $0.group == .chest && $0.sets == 5 })
        #expect(draft.volumeBefore[.chest] == 3)
    }

    @Test("a superset pairs an exercise with the next one, and splits again")
    func superset() throws {
        let draft = blank()
        let day = draft.plan.days[0].dayKey
        let picks = ["barbell-bench-press", "cable-fly"].compactMap(Catalog.exercise)
        draft.add(picks, to: day)
        let first = draft.plan.days[0].prescriptions[0].slotKey
        draft.toggleSuperset(first)
        #expect(draft.plan.days[0].prescriptions.map(\.superset) == ["A", "A"])
        draft.toggleSuperset(first)
        #expect(draft.plan.days[0].prescriptions.allSatisfy { $0.superset == nil })
    }
}
