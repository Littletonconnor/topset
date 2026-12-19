import Contracts
import Store
import Testing

@Suite("Plan text: set styles")
struct PlanTextStyleTests {
    @Test("a styled slot names its style after the load, and every style has a name and a how")
    func line() {
        var slot = PlanFixtures.slot("a.1", "x", load: 185)
        slot.scheme = .restPause
        slot.miniSets = 2
        #expect(PlanText.line(slot) == "3 × 6–8 · 185 lb · rest-pause ×2")
        slot.scheme = .myoReps
        slot.miniSets = nil
        #expect(PlanText.style(slot) == "myo-reps")
        slot.scheme = .drop
        slot.miniSets = 3
        #expect(PlanText.style(slot) == "drop set ×3")
        slot.scheme = .straight
        #expect(PlanText.style(slot) == nil)
        #expect(PlanText.styleName(.topBackoff) == "Top set + back-offs")
        #expect(Prescription.Scheme.allCases.allSatisfy { !PlanText.styleHow($0).isEmpty })
    }
}
