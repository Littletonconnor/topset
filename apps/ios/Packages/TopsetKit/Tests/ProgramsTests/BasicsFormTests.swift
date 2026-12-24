import Contracts
import Testing

@testable import Programs

@MainActor
@Suite("Building a program: the basics")
struct BasicsFormTests {
    @Test("moving one deload week keeps the others, and how much lighter they are")
    func deloadWeeks() {
        let two = PlanDeload(weeks: [4, 8], setsDelta: -2, loadPct: -15)
        #expect(DeloadPicker.moving(two, at: 0, to: 5) == PlanDeload(weeks: [5, 8], setsDelta: -2, loadPct: -15))
        #expect(DeloadPicker.moving(two, at: 1, to: nil) == PlanDeload(weeks: [4], setsDelta: -2, loadPct: -15))
        #expect(DeloadPicker.moving(nil, at: 0, to: 6) == PlanDeload(weeks: [6]))
        #expect(DeloadPicker.moving(PlanDeload(weeks: [4]), at: 0, to: nil) == nil)
    }
}
