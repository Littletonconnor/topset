import Foundation
import Store
import Testing

@testable import Home

@Suite("Home sections")
struct HomeScreenSectionsTests {
    @Test("the ask row names the one connected AI, and says your AI for several")
    func askName() {
        #expect(HomeScreen.askName([AIConnection(client: .chatgpt)]) == "ChatGPT")
        #expect(HomeScreen.askName([AIConnection(client: .claude), AIConnection(client: .claude)]) == "Claude")
        #expect(HomeScreen.askName([AIConnection(client: .claude), AIConnection(client: .gemini)]) == "your AI")
    }
}
