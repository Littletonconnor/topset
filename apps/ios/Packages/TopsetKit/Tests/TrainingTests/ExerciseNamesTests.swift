import Foundation
import Testing

@testable import Training

/// The exercise-names fixture, which the TypeScript name index also runs.
struct ExerciseNamesDocument: Decodable, Sendable {
    struct Words: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let expected: [String]

        var testDescription: String { name }
    }

    struct Match: Decodable, Sendable, CustomTestStringConvertible {
        struct Expected: Decodable, Sendable {
            let id: String?
            let sure: Bool
        }

        let name: String
        let source: String
        let expected: Expected

        var testDescription: String { "\(source): \(name)" }
    }

    let words: [Words]
    let matches: [Match]

    static let loaded = loadFixture("exercise-names", as: ExerciseNamesDocument.self)
}

@Suite("Exercise names")
struct ExerciseNamesTests {
    static let cases = (try? ExerciseNamesDocument.loaded.get().words) ?? []

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try ExerciseNamesDocument.loaded.get().words.count > 10)
    }

    @Test("names split into the fixture's words", arguments: cases)
    func matchesFixture(_ testCase: ExerciseNamesDocument.Words) {
        #expect(ExerciseNames.words(testCase.name) == testCase.expected)
    }

    @Test("equipment ids read as gear words, each once")
    func equipmentGear() {
        let gear = ExerciseNames.equipmentGear([
            "ez_bar", "bench", "rope_attachment", "smith_machine", "plate_loaded_machine",
        ])
        #expect(gear == ["ez", "rope", "smith", "plate", "machine"])
    }
}
