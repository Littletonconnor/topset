import Contracts
import Testing

@testable import Programs

@MainActor
@Suite("Weight in Sets and reps")
struct SlotEditorSheetPercentTests {
    private let byEffort = Prescription(
        slotKey: "a.1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 5, max: 5), target: .rpe,
        rpe: WireRange(min: 8, max: 8))

    @Test("picking a percent takes the lifter's max, and going back restores what was there")
    func percent() {
        let percent = SlotEditorSheet.weighed(byEffort, by: .percent, was: byEffort, maxLb: 315)
        #expect(percent.target == .percentOfE1RM(80, maxLb: 315))
        #expect(SlotEditorSheet.weighed(percent, by: .effort, was: byEffort, maxLb: 315) == byEffort)
    }

    @Test("leaving a percent drops its open last set and gives the lift an effort to aim for")
    func leaving() {
        var slot = byEffort
        slot.target = .percentOfE1RM(85, maxLb: 315)
        slot.amrapLast = true
        slot.rpe = nil
        let effort = SlotEditorSheet.weighed(slot, by: .effort, was: slot, maxLb: 315)
        #expect(effort.target == .rpe)
        #expect(!effort.amrapLast)
        #expect(effort.rpe == WireRange(min: 8, max: 8))
        #expect(SlotEditorSheet.weighed(effort, by: .percent, was: slot, maxLb: 315).amrapLast)
    }
}
