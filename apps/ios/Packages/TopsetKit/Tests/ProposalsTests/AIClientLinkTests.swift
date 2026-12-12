import Foundation
import Testing

@testable import Proposals

@Suite("AI client link")
struct AIClientLinkTests {
    @Test("Claude and ChatGPT open with the message typed; other AIs have no link")
    func links() throws {
        let claude = try #require(AIClientLink.ask("Claude", prompt: "Send a fresh version."))
        #expect(claude.host == "claude.ai")
        #expect(claude.absoluteString.contains("q=Send%20a%20fresh%20version."))
        #expect(AIClientLink.ask("ChatGPT", prompt: "Hi")?.host == "chatgpt.com")
        #expect(AIClientLink.ask("Gemini", prompt: "Hi") == nil)
    }
}
