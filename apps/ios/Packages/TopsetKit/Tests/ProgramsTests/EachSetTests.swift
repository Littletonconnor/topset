import Contracts
import Testing
import Training

@testable import Programs

@MainActor
@Suite("A weight for each set in Sets and reps")
struct EachSetTests {
    private let each = EachSet(maxLb: 315, nextLb: 250, gym: .standard)
    private let straight = Prescription(
        slotKey: "a.1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 5, max: 5), target: .rpe,
        rpe: WireRange(min: 8, max: 8))

    private func styled(_ slot: Prescription, _ style: SlotEditorSheet.Style, was: Prescription? = nil) -> Prescription
    {
        SlotEditorSheet.styled(slot, style, was: was ?? straight, by: each)
    }

    @Test("picking it starts the sets at 65, 75 and 85% of the lifter's max")
    func starts() {
        let slot = styled(straight, .eachSet)
        #expect(slot.bySet.map(\.pct) == [65, 75, 85])
        #expect(slot.bySet.map { each.weight(of: $0, in: slot) } == ["200 lb", "235 lb", "265 lb"])
        #expect(slot.target == .percentOfE1RM(85, maxLb: 315))
        #expect(slot.rpe == nil)
    }

    @Test("going back to straight sets restores the effort")
    func leaves() {
        let back = styled(styled(straight, .eachSet), .scheme(.straight))
        #expect(back.bySet.isEmpty)
        #expect(back.rpe == straight.rpe)
        #expect(back.sets == 3)
    }

    @Test("a lift with a set weight climbs to it, and coming back keeps the program's own sets")
    func fromWeight() {
        var pounds = straight
        pounds.target = .load(lb: 225)
        let slot = styled(pounds, .eachSet)
        #expect(slot.bySet.last?.loadLb == 225)
        #expect(slot.target == .load(lb: 225))
        #expect(slot.bySet.allSatisfy { $0.pct == nil })
        #expect(styled(styled(slot, .scheme(.drop), was: slot), .eachSet, was: slot) == slot)
    }

    @Test("percents turn into the weights they make, and back")
    func sources() {
        let percent = styled(straight, .eachSet)
        let typed = each.weighed(percent, byPercent: false)
        #expect(typed.bySet.map(\.loadLb) == [205, 235, 265])
        #expect(typed.target == .load(lb: 265))
        let again = each.weighed(typed, byPercent: true)
        #expect(again.bySet.map(\.pct) == [65, 75, 84])
        #expect(again.target == .percentOfE1RM(84, maxLb: 315))
    }

    @Test("with no max yet, percents show no weight")
    func noMax() {
        let unknown = EachSet(maxLb: nil, nextLb: nil, gym: .standard)
        let slot = unknown.started(straight)
        #expect(slot.target == .percentOfE1RM(85, maxLb: nil))
        #expect(slot.bySet.allSatisfy { unknown.weight(of: $0, in: slot) == nil })
    }

    @Test("offered after back-offs, and only on lifts with a weight to set")
    func offered() {
        let styles = SlotEditorSheet.styles(for: straight, eachSet: true)
        #expect(styles.map(\.name).prefix(3) == ["Straight sets", "Top set + back-offs", "A weight for each set"])
        #expect(!SlotEditorSheet.styles(for: straight, eachSet: false).contains(.eachSet))
    }

    @Test("a change goes to the program, never to one week")
    func edits() {
        let slot = styled(straight, .eachSet)
        var edit = SlotEdit(slot, week: .init(shown: slot))
        #expect(!edit.isChanged)
        edit.draft.bySet[2].pct = 90
        edit.draft = edit.draft.ledByHeaviest()
        #expect(edit.thisWeek == nil)
        #expect(edit.fromNowOn?.target == .percentOfE1RM(90, maxLb: 315))
    }
}
