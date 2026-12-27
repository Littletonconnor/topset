import Store
import Testing
import Training

@testable import Home

@Suite("Get set up on Today")
struct StarterSectionTests {
    @Test("the practice card shows the first set practice asks for, in the lifter's unit")
    func practice() {
        #expect(StarterSection.practiceSet(unit: .pounds) == "135 × 10")
        #expect(StarterSection.practiceSet(unit: .kilograms) == "60 × 10")
    }
}
