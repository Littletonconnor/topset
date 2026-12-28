import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// Signing up makes an account and nothing else: what a program needs is asked once the lifter wants one.
    @MainActor
    @Suite("Signing up", .serialized)
    struct SigningUp {
        @Test("one tap on Welcome opens Today, with nothing to answer first")
        func straightToToday() async throws {
            let app = try OpenApp("nobody")
            await app.reading.settle(limit: 20)
            tap("Start without an account", in: app)
            await wait(for: "Get set up", in: app)
            let words = app.reading.words
            #expect(words.contains("What will you train?"), "Today didn't open: \(words)")
            #expect(words.contains("Get set up"))
            #expect(!words.contains("About you"))
            #expect(await app.problems() == [])
            await app.close()
        }

        @Test("Find my program asks how long they have lifted once, and Today stops asking")
        func asksOnce() async throws {
            let app = try OpenApp("just-signed-up", on: "home")
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains("Set your goal"))
            tap("Find my program", in: app)
            await app.reading.settle(limit: 20)
            tap("Muscle all over", in: app)
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains("How long have you been lifting?"))
            tap("Under a year", in: app)
            await app.reading.settle(limit: 20)
            tap("3 days", in: app)
            await wait(for: "First Full Body", in: app)
            #expect(app.reading.words.contains { $0.contains("First Full Body") }, "\(app.reading.words)")
            #expect(await app.problems() == [])
            await app.close()
        }

        @Test("a ready-made program moves to other days on its own page, and starts from there")
        func movesADay() async throws {
            let app = try OpenApp("just-signed-up", on: "home")
            await app.reading.settle(limit: 20)
            for words in ["Find my program", "Muscle all over", "Under a year", "3 days"] {
                tap(words, in: app)
                await app.reading.settle(limit: 20)
            }
            await wait(for: "When you train", in: app)
            // Off Friday and on to Tuesday, by the letters on the strip.
            for letter in ["F", "T"] {
                tap(letter, in: app)
                await app.reading.settle(limit: 20)
            }
            #expect(app.reading.buttons.contains { $0.words.hasPrefix("Tue Full Body") })
            tap("Start", in: app)
            await wait(for: "Week 1", in: app)
            #expect(!app.reading.words.contains("When you train"), "It didn't start: \(app.reading.words)")
            #expect(await app.problems() == [])
            await app.close()
        }

        /// Work off the main thread, such as finding a program, finishes in its own time on a busy machine.
        private func wait(for words: String, in app: OpenApp) async {
            for _ in 0..<50 {
                await app.reading.settle(limit: 20)
                if app.reading.words.contains(where: { $0.contains(words) }) { return }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }

        private func tap(_ words: String, in app: OpenApp) {
            let buttons = app.reading.buttons.filter(\.isEnabled)
            let button = buttons.first { $0.words == words } ?? buttons.first { $0.words.hasPrefix(words) }
            #expect(button != nil, "No \(words) to tap in \(app.reading.buttons.map(\.words))")
            button?.tap()
        }
    }
}
