import Testing
import Training

@testable import Store

@MainActor
@Suite("Setup steps")
struct SetupStepTests {
    @Test("the two questions lead to the first program, which ends setup")
    func order() {
        #expect(SetupStep.aboutYou.next == .firstProgram)
        #expect(SetupStep.firstProgram.next == nil)
    }

    @Test("a lifter closed on a step setup no longer has picks up at the first program")
    func retired() {
        let athlete = Athlete(
            displayName: "Sam", email: nil, appleUserID: nil, signIn: .device, goal: .muscle, experience: .new)
        #expect(athlete.setupStep == .firstProgram)
        for step in ["week", "gym", "notifications", "import"] {
            athlete.setupStepRaw = step
            #expect(athlete.setupStep == .firstProgram)
        }
        athlete.setupStep = nil
        #expect(athlete.setupStep == nil)
    }
}
