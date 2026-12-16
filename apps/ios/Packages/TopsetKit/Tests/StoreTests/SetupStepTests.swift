import Store
import Testing
import Training

@Suite("Setup steps")
struct SetupStepTests {
    @Test("steps run in the canvas's order and end after the first program")
    func order() {
        var steps: [SetupStep] = []
        var step: SetupStep? = .first
        while let current = step {
            steps.append(current)
            step = current.next
        }
        #expect(
            steps == [.week, .gym, .progression, .health, .notifications, .connectAI, .importHistory, .firstProgram])
    }

    @Test("a new lifter skips the gym and how weights go up; others see every step")
    func newLifter() {
        var steps: [SetupStep] = []
        var step: SetupStep? = .first
        while let current = step {
            steps.append(current)
            step = current.next(for: .new)
        }
        #expect(steps == [.week, .health, .notifications, .connectAI, .importHistory, .firstProgram])
        #expect(SetupStep.week.next(for: .intermediate) == .gym)
    }

    @Test("without an account, Connect your AI waits until the lifter signs in")
    func withoutAccount() {
        #expect(SetupStep.notifications.next(for: .intermediate, hasAccount: false) == .importHistory)
        #expect(SetupStep.notifications.next(for: .intermediate) == .connectAI)
    }
}
