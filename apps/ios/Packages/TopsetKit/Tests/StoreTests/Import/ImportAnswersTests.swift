import Foundation
import HistoryFiles
import Testing

@testable import Store

@Suite("Import answers")
struct ImportAnswersTests {
    @Test("answers are kept per app, by name, and a new answer replaces the old")
    func perSource() throws {
        let suite = "import-answers-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let macroFactor = ImportAnswers(source: .macroFactor, defaults: defaults)
        macroFactor.save([
            "DB Incline Press": "incline-dumbbell-bench-press", "Jefferson Curl": ImportAnswers.ownExercise,
        ])
        #expect(macroFactor.answer(for: "db incline press") == "incline-dumbbell-bench-press")
        #expect(macroFactor.answer(for: "Jefferson Curl") == ImportAnswers.ownExercise)
        #expect(ImportAnswers(source: .strong, defaults: defaults).answer(for: "DB Incline Press") == nil)
        macroFactor.save(["DB Incline Press": "incline-barbell-bench-press"])
        #expect(macroFactor.answer(for: "DB Incline Press") == "incline-barbell-bench-press")
        #expect(macroFactor.all.count == 2)
    }
}
