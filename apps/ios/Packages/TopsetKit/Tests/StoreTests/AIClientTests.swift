import Foundation
import Store
import Testing

@Suite("AI clients")
struct AIClientTests {
    @Test("every app's steps carry the one Topset address")
    func steps() {
        for client in AIClient.allCases {
            #expect(client.stepsText.contains(AIClient.serverURL))
            #expect(client.stepsText.contains(client.whereToAdd))
        }
        #expect(AIClient.serverURL.hasSuffix(AIClient.serverAddress))
    }

    @Test("another app reads as your AI app and lists as Another app")
    func other() {
        #expect(AIClient.other.name == "your AI app")
        #expect(AIClient.other.title == "Another app")
        #expect(AIClient.claude.title == "Claude")
    }

    @Test("only Claude can be added from the phone, so only Claude has an Open link")
    func openLinks() {
        #expect(AIClient.claude.openURL?.absoluteString == "https://claude.ai/customize/connectors")
        #expect(AIClient.chatgpt.openURL == nil)
        #expect(AIClient.gemini.openURL == nil)
    }
}
