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

    @Test("a new lifter's plan has no planned deload week; an intermediate's has week 6")
    func deloadByExperience() {
        let new = PlanDraft.blank(goal: .muscle, experience: .new, startingLoad: { _ in nil })
        #expect(new.plan.deload == nil)
        #expect(blank().plan.deload?.weeks == [6])
    }

    @Test("a program left without a name is called by its length and goal")
    func names() {
        let draft = blank()
        draft.goal = .strength
        draft.plan.name = "  "
        draft.nameIfBlank()
        #expect(draft.plan.name == "8-week strength")
        draft.plan.name = "Winter"
        draft.nameIfBlank()
        #expect(draft.plan.name == "Winter")
    }

    @Test("a filled-in name follows a new length and goal, and a blank one still has a title")
    func filledName() {
        let draft = blank()
        draft.nameIfBlank()
        #expect(draft.plan.name == "8-week muscle")
        draft.plan.weeks = 10
        draft.goal = .strength
        draft.nameIfBlank()
        #expect(draft.plan.name == "10-week strength")
        draft.plan.name = " "
        #expect(draft.displayName == "10-week strength")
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

    @Test("an added exercise gets the goal's range, no rest of its own and its last load")
    func adds() throws {
        let draft = blank()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let day = draft.plan.days[0].dayKey
        draft.add([bench], to: day)
        let added = try #require(draft.plan.days[0].prescriptions.first)
        #expect(added.slotKey == "\(day).1")
        #expect(added.reps == WireRange(min: 6, max: 10))
        #expect(added.target == .load(lb: 185))
        #expect(added.restSeconds == nil)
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

    @Test("a superset groups exercises in the chosen order where the first stood, the last resting for the round")
    func arrangesSuperset() throws {
        let draft = blank()
        let day = draft.plan.days[0].dayKey
        let picks = ["barbell-bench-press", "barbell-row", "cable-fly", "dumbbell-lateral-raise"].compactMap(
            Catalog.exercise)
        draft.add(picks, to: day)
        let keys = draft.plan.days[0].prescriptions.map(\.slotKey)
        draft.arrangeSuperset([keys[3], keys[1]], restSeconds: 60)
        let slots = draft.plan.days[0].prescriptions
        #expect(slots.map(\.slotKey) == [keys[0], keys[3], keys[1], keys[2]])
        #expect(slots.map(\.superset) == [nil, "A", "A", nil])
        #expect(slots[2].restSeconds == 60)
        #expect(draft.supersetSlots(of: keys[1]).map(\.slotKey) == [keys[3], keys[1]])
    }

    @Test("editing a superset adds a third lift, takes one out, or ungroups, and order stays")
    func editsSuperset() throws {
        let draft = blank()
        let day = draft.plan.days[0].dayKey
        let picks = ["barbell-bench-press", "barbell-row", "cable-fly"].compactMap(Catalog.exercise)
        draft.add(picks, to: day)
        let keys = draft.plan.days[0].prescriptions.map(\.slotKey)
        draft.arrangeSuperset([keys[0], keys[1]], restSeconds: 90)
        draft.arrangeSuperset(keys, previous: [keys[0], keys[1]], restSeconds: 90)
        #expect(draft.plan.days[0].prescriptions.map(\.superset) == ["A", "A", "A"])
        draft.arrangeSuperset([keys[0], keys[2]], previous: keys, restSeconds: 90)
        #expect(draft.plan.days[0].prescriptions.map(\.slotKey) == [keys[0], keys[2], keys[1]])
        #expect(draft.plan.days[0].prescriptions.map(\.superset) == ["A", "A", nil])
        draft.ungroup(keys[2])
        #expect(draft.plan.days[0].prescriptions.allSatisfy { $0.superset == nil })
        #expect(draft.plan.days[0].prescriptions.map(\.slotKey) == [keys[0], keys[2], keys[1]])
    }
}
