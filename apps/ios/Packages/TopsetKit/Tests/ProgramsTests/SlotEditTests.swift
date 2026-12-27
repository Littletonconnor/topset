import Contracts
import Testing

@testable import Programs

@Suite("Changing one lift, for this week or from now on")
struct SlotEditTests {
    private let squat = Prescription(
        slotKey: "lower.1", exerciseID: "front-squat", sets: 3, reps: WireRange(min: 6, max: 8), target: .load(lb: 185))

    /// The squat as this week opens it.
    private func edit(sets: Int = 3, at lb: Double = 190, inProgram: Bool = true) -> SlotEdit {
        var shown = squat
        shown.sets = sets
        shown.target = .load(lb: lb)
        return SlotEdit(squat, week: .init(shown: shown, isInProgram: inProgram))
    }

    @Test("the sheet opens on this week's sets and weight, with nothing to save")
    func opens() {
        let edit = edit(sets: 2)
        #expect(edit.draft.sets == 2)
        #expect(edit.weekStartLb == 190)
        #expect(!edit.isChanged && edit.thisWeek == nil && edit.fromNowOn == nil)
    }

    @Test("sets and weight can last one week or from now on")
    func setsAndWeight() {
        var edit = edit()
        edit.draft.sets = 4
        edit.weekLb = 200
        #expect(
            edit.thisWeek == [.changeSets(slotKey: "lower.1", delta: 1), .setLoad(slotKey: "lower.1", loadLb: 200)])
        #expect(edit.fromNowOn?.sets == 4)
        #expect(edit.fromNowOn?.target == .load(lb: 200))
        // The lift has a next weight of its own, so this week is told the new one too.
        #expect(edit.withFromNowOn == [.setLoad(slotKey: "lower.1", loadLb: 200)])
    }

    @Test("a weight put back saves nothing")
    func putBack() {
        var edit = edit()
        edit.weekLb = 190
        #expect(!edit.isChanged && edit.thisWeek == nil && edit.fromNowOn == nil)
    }

    @Test("a big change of sets for one week is several small ones")
    func manySets() {
        var edit = edit()
        edit.draft.sets = 8
        #expect(edit.thisWeek?.count == 3)
        edit.draft.sets = 1
        #expect(edit.thisWeek == [.changeSets(slotKey: "lower.1", delta: -2)])
    }

    @Test("new reps, rest or effort need the program")
    func reps() {
        var edit = edit()
        edit.draft.reps = WireRange(min: 8, max: 10)
        #expect(edit.thisWeek == nil)
        #expect(edit.fromNowOn?.reps?.max == 10)
        #expect(edit.withFromNowOn.isEmpty)
    }

    @Test("a lighter week's sets stay out of the program, and typed ones show this week too")
    func deload() {
        var edit = edit(sets: 2)
        edit.draft.restSeconds = 90
        #expect(edit.fromNowOn?.sets == 3)
        edit.draft.sets = 4
        #expect(edit.fromNowOn?.sets == 4)
        #expect(edit.withFromNowOn == [.changeSets(slotKey: "lower.1", delta: 1)])
    }

    @Test("a weight that goes by effort changes this week, and the program stays by effort")
    func byEffort() {
        var plan = squat
        plan.target = .rpe
        var edit = SlotEdit(plan, week: .init(shown: squat))
        edit.weekLb = 195
        #expect(edit.thisWeek == [.setLoad(slotKey: "lower.1", loadLb: 195)])
        #expect(edit.fromNowOn == nil)
        edit.weekLb = nil
        edit.draft.target = .load(lb: 205)
        #expect(edit.thisWeek == [.setLoad(slotKey: "lower.1", loadLb: 205)])
        #expect(edit.fromNowOn?.target == .load(lb: 205))
    }

    @Test("a lift that is only here this week never reaches the program")
    func weekOnly() {
        var edit = edit(inProgram: false)
        edit.draft.sets = 2
        #expect(edit.isWeekOnly && edit.fromNowOn == nil)
        #expect(edit.thisWeek == [.changeSets(slotKey: "lower.1", delta: -1)])
    }

    @Test("a day of another week changes the program alone")
    func otherWeek() {
        var edit = SlotEdit(squat)
        edit.draft.target = .load(lb: 195)
        #expect(edit.weekStartLb == nil && edit.thisWeek == nil)
        #expect(edit.fromNowOn?.target == .load(lb: 195))
        #expect(edit.withFromNowOn.isEmpty)
    }

    @Test("help taken off has no weight to change for a week")
    func assisted() {
        var plan = squat
        plan.target = .assisted(assistLb: 40)
        #expect(SlotEdit(plan, week: .init(shown: plan)).weekStartLb == nil)
    }
}
