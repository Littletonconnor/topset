import Testing

@testable import DesignSystem

@MainActor
@Suite("AI marks")
struct AIMarkTests {
    @Test("stored client names pick their brand, and Grok Build is stored as cursor")
    func brands() {
        #expect(AIMark.Brand(rawValue: "claude") == .claude)
        #expect(AIMark.Brand(rawValue: "chatgpt") == .chatgpt)
        #expect(AIMark.Brand(rawValue: "gemini") == .gemini)
        #expect(AIMark.Brand(rawValue: "cursor") == .grokBuild)
        #expect(AIMark.Brand(rawValue: "someone-else") == nil)
    }

    @Test("each app's initials match the design")
    func letters() {
        #expect(AIMark.Brand.allCases.map(\.letters) == ["C", "GPT", "G", "GB", "•"])
    }
}
