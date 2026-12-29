import Foundation
import Store
import SwiftData
import SwiftUI
import Testing

extension WholeAppTests {
    /// Every screen for a lifter with as much of everything as Topset takes: six years of workouts, fifty friends and
    /// the longest names.
    @MainActor
    @Suite("Limits", .serialized)
    struct Limits {
        @Test("every screen reads well with six years of training and fifty friends")
        func everyScreen() async throws {
            // Six years take a while to load, so every screen opens on the same ones.
            var lifter: ModelContainer?
            for screen in EveryScreen.screens {
                let app = try OpenApp("limits", on: screen, lifter: lifter)
                lifter = app.container
                for problem in Set(await app.problems()) { Issue.record("\(screen): \(problem)") }
                // No page left over from an old result covers Today.
                if screen == "home" { #expect(app.reading.words.contains("Waiting on you")) }
                // Five friends are called Riley, so "Riley" alone is nobody.
                let unclear = app.reading.words.filter { $0.contains(/Riley(?! \p{Lu})/) }
                #expect(unclear.isEmpty, "\(screen)")
                await app.close()
            }
        }
    }
}
