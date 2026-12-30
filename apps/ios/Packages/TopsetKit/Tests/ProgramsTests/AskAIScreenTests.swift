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

    @Test("Programs and the build review name the connected AIs, not Claude by default")
    func elsewhere() {
        let none = AskAIChoice(connections: [], remembered: nil)
        let one = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(BuildReviewScreen.aiFooter(one).hasPrefix("ChatGPT can read this program"))
        #expect(BuildReviewScreen.aiFooter(none).hasPrefix("A connected AI can propose changes"))
    }
}
