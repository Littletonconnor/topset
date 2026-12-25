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

    private func athlete(_ experience: Experience) -> Athlete {
        Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: experience)
    }
}
