import Store
import Testing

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
}
