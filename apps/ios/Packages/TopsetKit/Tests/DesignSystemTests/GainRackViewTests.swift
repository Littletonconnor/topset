import Testing

@testable import DesignSystem

@Suite("A lift's name on a shelf")
struct GainRackViewTests {
    @Test("two lines as even as they can be, whole words only")
    func lines() {
        let split = GainRackView.lines("Close-Grip Bench Press")
        #expect(split.first == "Close-Grip" && split.second == "Bench Press")
        #expect(GainRackView.lines("Squat").second == nil)
    }
}
