import Testing

@testable import Training

@Suite("Pace")
struct PaceTests {
    struct Document: Decodable, Sendable {
        let pace: [PaceCase]
    }

    struct Input: Decodable, Sendable {
        let points: [PacePoint]
        let experience: Experience
        let mechanic: Mechanic
    }

    struct PaceCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let expected: Pace

        var testDescription: String { name }
    }

    static let loaded = loadFixture("pace", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().pace.count > 5)
    }

    @Test("pace matches pace.json", arguments: document?.pace ?? [])
    func matches(_ testCase: PaceCase) {
        let input = testCase.input
        #expect(Pace.of(input.points, experience: input.experience, mechanic: input.mechanic) == testCase.expected)
    }
}
