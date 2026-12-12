import Testing

@testable import DesignSystem

struct AppTileTests {
    @Test func eachAppHasItsLetters() {
        #expect(AppTile.App.claude.letters == "C")
        #expect(AppTile.App.chatgpt.letters == "GPT")
        #expect(AppTile.App.gemini.letters == "G")
        #expect(AppTile.App.cursor.letters == "GB")
        #expect(AppTile.App(rawValue: "someday-ai") == nil)
    }
}
