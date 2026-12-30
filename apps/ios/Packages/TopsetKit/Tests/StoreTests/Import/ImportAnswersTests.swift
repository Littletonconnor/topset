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
        #expect(macroFactor.all["db incline press"] == "incline-dumbbell-bench-press")
        #expect(macroFactor.all["jefferson curl"] == ImportAnswers.ownExercise)
        #expect(ImportAnswers(source: .strong, defaults: defaults).all["db incline press"] == nil)
        macroFactor.save(["DB Incline Press": "incline-barbell-bench-press"])
        #expect(macroFactor.all["db incline press"] == "incline-barbell-bench-press")
        #expect(macroFactor.all.count == 2)
    }
}
