import Foundation
import Store
import Testing

@Suite("AI clients")
struct AIClientTests {
    @Test("every app's steps carry the one Topset address")
    func steps() {
        for client in AIClient.allCases {
            #expect(client.stepsText.contains(AIClient.serverURL))
            #expect(client.steps.count == 3)
            for step in client.plainSteps {
                #expect(client.stepsText.contains(step))
                #expect(!step.contains("*"))
            }
        }
        #expect(AIClient.serverURL.hasSuffix(AIClient.serverAddress))
    }

    @Test("another app reads as your AI app and lists as Another app")
    func other() {
        #expect(AIClient.other.name == "your AI app")
        #expect(AIClient.other.title == "Another app")
        #expect(AIClient.claude.title == "Claude")
    }

    @Test("every named app says which company makes it, before anything is shared")
    func makers() {
        #expect(AIClient.claude.maker == "Anthropic")
        #expect(AIClient.chatgpt.maker == "OpenAI")
        #expect(AIClient.gemini.maker == "Google")
        #expect(AIClient.cursor.maker == "xAI")
        #expect(AIClient.other.maker == nil)
    }

    @Test("only Claude can be added from the phone, so only Claude has an Open link")
    func openLinks() {
        #expect(AIClient.claude.openURL?.absoluteString == "https://claude.ai/customize/connectors")
        #expect(AIClient.chatgpt.openURL == nil)
        #expect(AIClient.gemini.openURL == nil)
    }

    @Test("Claude and ChatGPT open with the prompt typed in; Gemini opens to paste; desktop apps open nothing")
    func askLinks() throws {
        let claude = try #require(AIClient.claude.askURL(prompt: "Build me a program & keep squats"))
        #expect(claude.host == "claude.ai")
        #expect(claude.path == "/new")
        let query = URLComponents(url: claude, resolvingAgainstBaseURL: false)?.queryItems
        #expect(query == [URLQueryItem(name: "q", value: "Build me a program & keep squats")])
        #expect(AIClient.chatgpt.askURL(prompt: "Hi")?.host == "chatgpt.com")
        #expect(AIClient.gemini.askURL(prompt: "Hi")?.absoluteString == "https://gemini.google.com/app")
        #expect(AIClient.cursor.askURL(prompt: "Hi") == nil)
        #expect(AIClient.other.askURL(prompt: "Hi") == nil)
        #expect(AIClient.chatgpt.askStyle == .prefilled)
        #expect(AIClient.gemini.askStyle == .copyAndOpen)
        #expect(AIClient.cursor.askStyle == .copyOnly)
    }
}
