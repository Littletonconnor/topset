import SwiftUI
import Testing
import UIKit

extension WholeAppTests {
    /// A friend's link copied by its page before Topset was installed.
    @MainActor
    @Suite("Coming from a friend's link", .serialized)
    struct Pasted {
        @Test("Paste keeps the invite, and it opens once they are in")
        func opensAfter() async throws {
            let app = try await welcome(copied: "https://mcp.gettopset.app/f/K7M2QX9V4T")
            try #require(await app.button(saying: "Paste")).tap()
            #expect(await shows("Invite saved. Sign in to accept it.", in: app))
            try #require(await app.button(saying: "Start without an account")).tap()
            #expect(await shows("Sign in to add friends", in: app))
            #expect(await app.problems() == [])
            await app.close()
            UIPasteboard.general.string = nil
        }

        @Test("a shared workout's link opens the ask, never a friendship")
        func workout() async throws {
            let app = try await welcome(copied: "https://mcp.gettopset.app/w/K7M2QX9V4T")
            try #require(await app.button(saying: "Paste")).tap()
            try #require(await app.button(saying: "Start without an account")).tap()
            #expect(await shows("Sign in to add friends", in: app))
            await app.close()
            UIPasteboard.general.string = nil
        }

        @Test("another link says what to copy, and nothing to paste asks nothing")
        func other() async throws {
            let app = try await welcome(copied: "https://example.com")
            try #require(await app.button(saying: "Paste")).tap()
            #expect(await shows("Copy your friend’s link, then paste it here", in: app))
            await app.close()
            UIPasteboard.general.string = nil
            let quiet = try await welcome(copied: nil)
            await quiet.reading.settle(limit: 20)
            #expect(!quiet.reading.words.contains("Invited by a friend?"))
            await quiet.close()
        }

        private func welcome(copied: String?) async throws -> OpenApp {
            UIPasteboard.general.string = copied
            let app = try OpenApp("nobody")
            if copied != nil { #expect(await shows("Invited by a friend?", in: app)) }
            return app
        }

        private func shows(_ words: String, in app: OpenApp) async -> Bool {
            for _ in 0..<100 {
                await app.reading.settle(limit: 20)
                if app.reading.words.contains(words) { return true }
                try? await Task.sleep(for: .milliseconds(20))
            }
            return false
        }
    }
}
