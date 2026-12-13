import Foundation
import Store
import Testing

@Suite("AI clients: the daily Home check-in")
struct AIClientScheduleTests {
    @Test("Claude and ChatGPT open a chat that asks them to schedule the check-in")
    func askInChat() throws {
        for client in [AIClient.claude, .chatgpt] {
            #expect(client.scheduleStyle == .askInChat)
            #expect(client.homeCheckButtonTitle == "Set up in \(client.name)")
            #expect(client.homeCheckSetupPrompt.hasPrefix("Schedule a task"))
            #expect(client.homeCheckSetupPrompt.contains(AIClient.homeCheckTask))
            let url = try #require(client.homeCheckURL)
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            #expect(query == [URLQueryItem(name: "q", value: client.homeCheckSetupPrompt)])
            #expect(client.homeCheckSteps.count == 3)
        }
    }

    @Test("Gemini copies the check-in and opens, since its schedules can't use Topset")
    func gemini() {
        #expect(AIClient.gemini.scheduleStyle == .askWhenYouLike)
        #expect(AIClient.gemini.homeCheckSetupPrompt == AIClient.homeCheckTask)
        #expect(AIClient.gemini.homeCheckURL?.absoluteString == "https://gemini.google.com/app")
    }

    @Test("desktop and other apps copy the check-in to paste into their scheduler")
    func pasteIntoTask() {
        for client in [AIClient.cursor, .other] {
            #expect(client.scheduleStyle == .pasteIntoTask)
            #expect(client.homeCheckURL == nil)
            #expect(client.homeCheckButtonTitle == "Copy check-in")
        }
    }

    @Test("the setup words fit in a link")
    func short() {
        for client in AIClient.allCases {
            #expect(client.homeCheckSetupPrompt.count < 2_000)
            #expect(client.homeCheckSetupPrompt.contains("get_home_context"))
        }
    }
}
