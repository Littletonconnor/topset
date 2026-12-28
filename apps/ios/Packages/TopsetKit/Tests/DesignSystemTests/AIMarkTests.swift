import Testing

@testable import DesignSystem

@MainActor
@Suite("AI marks")
struct AIMarkTests {
    @Test("stored client names pick their brand, and Grok is stored as cursor")
    func brands() {
        #expect(AIMark.Brand(rawValue: "claude") == .claude)
        #expect(AIMark.Brand(rawValue: "chatgpt") == .chatgpt)
        #expect(AIMark.Brand(rawValue: "gemini") == .gemini)
        #expect(AIMark.Brand(rawValue: "cursor") == .grok)
        #expect(AIMark.Brand(rawValue: "someone-else") == nil)
    }

    @Test("a draft signed by Grok or Grok Build gets Grok's tile")
    func authors() {
        #expect(AIMark.Brand(client: "grok") == .grok)
        #expect(AIMark.Brand(client: "grok build") == .grok)
        #expect(AIMark.Brand(client: "gemini") == .gemini)
        #expect(AIMark.Brand(client: "someone-else") == .other)
    }

    @Test("each app's initials match the design")
    func letters() {
        #expect(AIMark.Brand.allCases.map(\.letters) == ["C", "GPT", "G", "GK", "•"])
    }
}
