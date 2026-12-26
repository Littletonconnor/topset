import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Running words")
struct RunningWordsTests {
    private let words = RunningWords(unit: .mi)

    @Test("a kind goes by its name on the Cardio sheet, or the catalog's")
    func titles() {
        #expect(words.title("spin-bike") == "Spin class")
        #expect(words.title("open-water-swim") == "Open-Water Swim")
    }

    @Test("a mile time names its unit")
    func pace() {
        #expect(words.pace(556) == "9:16 /mi")
        #expect(RunningWords(unit: .km).paceTitle == "Km time")
    }

    @Test("a day before this year has its year")
    func dates() {
        let now = LocalDate.date(from: "2027-01-05") ?? .now
        let old = LocalDate.date(from: "2026-12-21") ?? .now
        #expect(words.date(old, now: now).contains("2026"))
        #expect(!words.date(old, now: old).contains("2026"))
    }
}
