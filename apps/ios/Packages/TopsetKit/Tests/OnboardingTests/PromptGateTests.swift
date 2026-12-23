import Testing

@testable import Onboarding

@MainActor
@Suite("PromptGate")
struct PromptGateTests {
    @Test("Continue works again when the lifter comes back to a primer already answered")
    func again() async {
        let gate = PromptGate()
        var prompts = 0
        await gate.run { prompts += 1 }
        #expect(!gate.isAsking)
        await gate.run { prompts += 1 }
        #expect(prompts == 2)
    }

    @Test("a second tap while the prompt is up asks nothing and moves on once")
    func doubleTap() async {
        let gate = PromptGate()
        var prompts = 0
        await gate.run {
            prompts += 1
            await gate.run { prompts += 1 }
        }
        #expect(prompts == 1)
    }
}
