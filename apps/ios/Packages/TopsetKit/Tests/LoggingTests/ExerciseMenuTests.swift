import Testing
import Training

@testable import Logging

@Suite("Exercise menu")
struct ExerciseMenuTests {
    @Test("Why this weight says whether Topset is still finding the weight, then why; no row with nothing to say")
    func why() {
        #expect(ExerciseMenu.why(nil, reason: nil) == nil)
        #expect(ExerciseMenu.why(.calibrated, reason: nil) == nil)
        #expect(ExerciseMenu.why(.settling, reason: "Hit 10, 11, 10.") == ["Settling in", "Hit 10, 11, 10."])
        #expect(ExerciseMenu.why(.finding, reason: nil) == ["Finding its weight"])
        #expect(ExerciseMenu.why(.calibrated, reason: "Adding 5.") == ["Adding 5."])
        #expect(
            ExerciseMenu.why(nil, reason: nil, onBlocks: true) == [
                "Set the bar on blocks or stacked plates so it starts at mid-shin."
            ])
    }
}
