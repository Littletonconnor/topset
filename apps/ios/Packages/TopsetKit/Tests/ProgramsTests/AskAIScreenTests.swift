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

    @Test("one connected AI is named; several are the AI you already use")
    func intro() {
        let one = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(AskAIScreen.intro(one).contains("You talk to ChatGPT"))
        let two = AskAIChoice(
            connections: [AIConnection(client: .chatgpt), AIConnection(client: .claude)], remembered: nil)
        #expect(AskAIScreen.intro(two).contains("the AI you already use"))
        #expect(AskAIScreen.intro(AskAIChoice(connections: [], remembered: nil)).contains("once it can read"))
        #expect(AskAIScreen.firstStepTitle(.cursor) == "Ask in Grok Build")
    }

    @Test("Programs and the build review name the connected AIs, not Claude by default")
    func elsewhere() {
        let none = AskAIChoice(connections: [], remembered: nil)
        #expect(ProgramsScreen.askDetail(none) == "Connect an AI first")
        let one = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(ProgramsScreen.askDetail(one) == "ChatGPT builds it")
        #expect(BuildReviewScreen.aiFooter(one).hasPrefix("ChatGPT can read this program"))
        #expect(BuildReviewScreen.aiFooter(none).hasPrefix("Once you connect an AI"))
    }
}
