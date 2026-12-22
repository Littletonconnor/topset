import Store
import Testing
import Training

@testable import Logging

@Suite("Effort: RPE or reps left")
struct EffortScaleTests {
    @Test("a lifter in their first year counts reps left; everyone else, and no profile, reads RPE")
    func scale() {
        #expect(EffortScale(athlete(.new)) == .repsLeft)
        #expect(EffortScale(athlete(.intermediate)) == .rpe)
        #expect(EffortScale(nil) == .rpe)
    }

    @Test("the same rating reads as RPE or as the reps left")
    func values() {
        #expect(EffortScale.rpe.value(8) == "8")
        #expect(EffortScale.repsLeft.value(8) == "2")
        #expect(EffortScale.repsLeft.value(6) == "4+")
        #expect(EffortScale.repsLeft.value(10) == "0")
        #expect(EffortScale.rpe.rated(8) == "RPE 8")
        #expect(EffortScale.repsLeft.rated(8) == "2 left")
        #expect(EffortScale.repsLeft.range(Bounds(min: 7, max: 8)) == "2–3 left")
        #expect(EffortScale.rpe.range(Bounds(min: 8, max: 8)) == "RPE 8")
    }

    @Test("limits and reasons follow the scale")
    func words() {
        #expect(EffortScale.rpe.atMost(8) == "RPE 8 or easier")
        #expect(EffortScale.repsLeft.atMost(8) == "2 or more left")
        #expect(EffortScale.repsLeft.reworded("Hit 10, 10 at RPE 9.") == "Hit 10, 10 with 1 left.")
        #expect(EffortScale.repsLeft.reworded("That was RPE 10.") == "That was 0 left.")
        #expect(EffortScale.rpe.reworded("Hit 10, 10 at RPE 9.") == "Hit 10, 10 at RPE 9.")
    }

    private func athlete(_ experience: Experience) -> Athlete {
        Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: experience)
    }
}
