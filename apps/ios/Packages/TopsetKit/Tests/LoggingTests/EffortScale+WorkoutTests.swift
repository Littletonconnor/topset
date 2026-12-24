import Store
import Testing
import Training

@testable import Logging

@Suite("Effort in a workout")
struct EffortScaleWorkoutTests {
    @Test("the workout reads its own lifter's scale, and RPE with no profile")
    func scale() {
        #expect(EffortScale(athlete(.new)) == .repsLeft)
        #expect(EffortScale(athlete(.intermediate)) == .rpe)
        #expect(EffortScale(Athlete?.none) == .rpe)
    }

    @Test("reasons follow the scale")
    func words() {
        #expect(EffortScale.repsLeft.reworded("Hit 10, 10 at RPE 9.") == "Hit 10, 10 with 1 left.")
        #expect(EffortScale.repsLeft.reworded("That was RPE 10.") == "That was 0 left.")
        #expect(EffortScale.rpe.reworded("Hit 10, 10 at RPE 9.") == "Hit 10, 10 at RPE 9.")
    }

    private func athlete(_ experience: Experience) -> Athlete {
        Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: experience)
    }
}
