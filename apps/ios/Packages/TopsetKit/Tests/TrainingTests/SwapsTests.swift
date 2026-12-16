import Testing

@testable import Training

@Suite("Swaps")
struct SwapsTests {
    struct Document: Decodable, Sendable {
        let catalog: [Swaps.Exercise]
        let cases: [SwapCase]
        let e1rm: [E1rmCase]
        let constraints: [ConstraintCase]
    }

    struct Input: Decodable, Sendable {
        let exerciseId: String
        let equipment: [String]?
        let avoidPatterns: [String]
        let logged: [String]
        let limit: Int?
    }

    struct SwapCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let expected: [Swaps.Candidate]

        var testDescription: String { name }
    }

    struct Replaced: Decodable, Sendable {
        let id: String
        let e1rmLb: Double
    }

    struct E1rmCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let from: Replaced
        let to: String
        let sex: String?
        let expected: Double?

        var testDescription: String { name }
    }

    struct Constraint: Decodable, Sendable {
        let area: String
        let note: String
    }

    struct ConstraintCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let constraints: [Constraint]
        let expected: [String]

        var testDescription: String { name }
    }

    static let loaded = loadFixture("swaps", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 3)
    }

    @Test("candidates match swaps.json", arguments: document?.cases ?? [])
    func candidates(_ testCase: SwapCase) throws {
        let catalog = Self.document?.catalog ?? []
        let exercise = try #require(catalog.first { $0.id == testCase.input.exerciseId })
        let input = testCase.input
        let limits = Swaps.Limits(
            equipment: input.equipment, avoidPatterns: input.avoidPatterns, logged: Set(input.logged),
            limit: input.limit ?? 12)
        #expect(Swaps.candidates(for: exercise, in: catalog, limits: limits) == testCase.expected)
    }

    @Test("first e1RMs match swaps.json", arguments: document?.e1rm ?? [])
    func firstE1rm(_ testCase: E1rmCase) {
        let found = Swaps.firstE1rm(
            from: testCase.from.id, e1rmLb: testCase.from.e1rmLb, to: testCase.to, sex: testCase.sex)
        #expect(found == testCase.expected)
    }

    @Test("avoided patterns match swaps.json", arguments: document?.constraints ?? [])
    func constraints(_ testCase: ConstraintCase) {
        #expect(Swaps.avoidedPatterns(testCase.constraints.map { ($0.area, $0.note) }) == testCase.expected)
    }
}
