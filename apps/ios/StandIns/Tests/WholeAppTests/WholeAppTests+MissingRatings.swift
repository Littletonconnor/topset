import SwiftUI
import Testing

extension WholeAppTests {
    /// Finish with sets not rated: the summary, no question, and one row there to rate them.
    @MainActor
    @Suite("Finish without a rating", .serialized)
    struct FinishUnrated {
        @Test("Finish opens the summary, and its row rates one set after another")
        func rate() async throws {
            let app = try OpenApp("mid-workout", on: "workout")
            try await logEverySet(app)
            try #require(await app.button(saying: "Finish")).tap()
            let row = try #require(await app.button(saying: "Add RPE to "))
            #expect(app.reading.words.contains("Workout complete"))
            #expect(!app.reading.words.contains { $0.hasPrefix("Finish ") })
            let before = try #require(count(row.words))
            row.tap()
            try #require(await app.button(saying: "10 Max")).tap()
            _ = try #require(await app.button(saying: "Undo"))
            #expect(app.reading.words.contains { count($0) == before - 1 })
            try #require(await app.button(saying: "Undo")).tap()
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains { count($0) == before })
            for _ in 0..<before {
                try #require(await app.button(saying: "8 2 left")).tap()
                try await Task.sleep(for: .milliseconds(400))
            }
            await app.reading.settle(limit: 20)
            #expect(!app.reading.buttons.contains { $0.words.contains("Add RPE to ") })
            #expect(await app.problems().isEmpty)
            await app.close()
        }

        private func logEverySet(_ app: OpenApp) async throws {
            for _ in 0..<60 {
                await app.reading.settle(limit: 20)
                guard let check = app.reading.buttons.first(where: { $0.words.hasPrefix("Log set") && $0.isEnabled })
                else { return }
                check.tap()
            }
        }

        private func count(_ words: String) -> Int? {
            words.firstMatch(of: #/Add RPE to (\d+) set/#).flatMap { Int($0.1) }
        }
    }
}
