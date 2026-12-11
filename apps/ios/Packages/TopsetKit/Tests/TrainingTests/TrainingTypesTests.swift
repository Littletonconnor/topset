import Foundation
import Testing

@testable import Training

@Suite("Training types")
struct TrainingTypesTests {
    @Test("halves round up, as JavaScript's Math.round does")
    func halvesRoundUp() {
        #expect(roundHalfUp(240.5) == 241)
        #expect(roundHalfUp(-0.5) == 0)
        #expect(roundHalfUp(2.49) == 2)
    }

    @Test("the standard gym is a 45 lb bar with 2.5 lb plates and 5 lb dumbbell steps")
    func standardGym() {
        #expect(GymInput.standard.barLb == 45)
        #expect(GymInput.standard.platesLb.min() == 2.5)
        #expect(GymInput.standard.dumbbells.stepLb == 5)
    }
}

/// Reads one of the JSON fixtures in packages/training/fixtures, which the
/// TypeScript math also runs, so both ports must produce the same numbers.
func fixture<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
    let root = URL(filePath: #filePath)
        .resolvingSymlinksInPath()
        .deletingLastPathComponent()  // TrainingTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // TopsetKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // ios
        .deletingLastPathComponent()  // apps
        .deletingLastPathComponent()  // repository root
    let url = root.appending(path: "packages/training/fixtures/\(name).json")
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(T.self, from: Data(contentsOf: url))
}

/// A fixture read once per suite. A failed read is kept, so the suite's
/// "has cases" test reports why instead of every case silently vanishing.
func loadFixture<T: Decodable & Sendable>(_ name: String, as type: T.Type) -> Result<T, FixtureError> {
    do {
        return .success(try fixture(name, as: type))
    } catch {
        return .failure(FixtureError(file: name, reason: String(describing: error)))
    }
}

struct FixtureError: Error, CustomStringConvertible {
    let file: String
    let reason: String

    var description: String { "\(file).json: \(reason)" }
}

/// Every fixture file is a list of named cases.
struct Cases<Case: Decodable & Sendable>: Decodable, Sendable {
    let cases: [Case]
}
