import Foundation
import Store
import Testing

@testable import Programs

@Suite("Ask your AI words")
struct AskAIScreenTests {
    @Test("the button names the app and says what it does")
    func button() {
        #expect(AskAIScreen.askTitle(.chatgpt) == "Ask ChatGPT")
        #expect(AskAIScreen.askTitle(.claude) == "Ask Claude")
        #expect(AskAIScreen.askTitle(.gemini) == "Copy prompt and open Gemini")
        #expect(AskAIScreen.askTitle(.cursor) == "Copy prompt")
    }

    @Test("the intro says what the AI does: one connected AI is named, several are your AI")
    func intro() {
        let one = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(AskAIScreen.intro(one).hasSuffix("ChatGPT builds it from your training, for you to review."))
        let two = AskAIChoice(
            connections: [AIConnection(client: .chatgpt), AIConnection(client: .claude)], remembered: nil)
        #expect(AskAIScreen.intro(two).hasSuffix("Your AI builds it from your training, for you to review."))
        #expect(AskAIScreen.intro(one, topic: .program(programID: "p")).hasPrefix("Tell ChatGPT what's going on"))
        let none = AskAIChoice(connections: [], remembered: nil)
        #expect(AskAIScreen.intro(none).hasPrefix("Connect the AI you already use"))
        #expect(AskAIScreen.intro(none, topic: .program(programID: "p")).hasPrefix("Connect the AI you already use"))
        #expect(AskAIScreen.intro(one, topic: .coachProgram).hasPrefix("Paste it or attach a photo. ChatGPT writes"))
        #expect(AskAIScreen.intro(none, topic: .coachProgram).hasPrefix("Connect the AI you already use"))
        #expect(AskAIScreen.firstStepDetail(.claude, topic: .coachProgram).contains("a photo of it"))
        #expect(AskAIScreen.firstStepTitle(.cursor) == "Ask in Grok Build")
    }

    @Test("Programs and the build review name the connected AIs, not Claude by default")
    func elsewhere() {
        let none = AskAIChoice(connections: [], remembered: nil)
        #expect(none.buildsDetail == "Connect an AI first")
        let one = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(one.buildsDetail == "ChatGPT builds it")
        #expect(BuildReviewScreen.aiFooter(one).hasPrefix("ChatGPT can read this program"))
        #expect(BuildReviewScreen.aiFooter(none).hasPrefix("A connected AI can propose changes"))
    }
}
