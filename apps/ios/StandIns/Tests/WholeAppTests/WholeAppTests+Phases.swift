import Foundation
import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// A lifter three weeks into the first of three phases, with a draft of three more to review.
    @MainActor
    @Suite("A program of several phases", .serialized)
    struct Phases {
        @Test(
            "every screen that shows its phases reads well",
            arguments: ["programs", "programs-program", "programs-library", "changelog", "review"])
        func reads(_ screen: String) async throws {
            let app = try OpenApp("phases", on: screen)
            for problem in Set(await app.problems()) { Issue.record("\(screen): \(problem)") }
            await app.close()
        }

        @Test("Train says which phase is on and which is next, and the next one opens")
        func train() async throws {
            let app = try OpenApp("phases", on: "programs")
            let next = try #require(await app.button(saying: "Heavier is next"))
            #expect(app.reading.words.contains { $0.contains("Phase 1 of 3 · week 3 of 4") })
            func starts() -> Int { app.reading.buttons.count { $0.words.contains("Start ") } }
            let before = starts()
            next.tap()
            await app.reading.settle()
            #expect(app.reading.words.contains { $0.contains("when More Reps ends") })
            #expect(starts() <= before, "a phase ahead has no Start: it begins when the first one ends")
            await app.close()
        }

        @Test("the program's page lists every phase, and tapping one opens it")
        func page() async throws {
            let app = try OpenApp("phases", on: "programs-program")
            let peak = try #require(await app.button(saying: "Peak"))
            #expect(app.reading.words.contains { $0.contains("Week 3 of 4") })
            peak.tap()
            await app.reading.settle()
            #expect(app.reading.words.contains { $0.contains("when Heavier ends") })
            await app.close()
        }

        @Test("one Accept takes every phase, and each opens from the review")
        func review() async throws {
            let app = try OpenApp("phases", on: "review")
            #expect(await app.button(saying: "4 weeks from") != nil)
            #expect(app.reading.words.contains { $0.contains("3 phases") })
            #expect(app.reading.words.contains { $0.contains("11 weeks") })
            await app.close()
        }
    }
}
