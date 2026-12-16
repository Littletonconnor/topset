import Testing

@testable import Training

@Suite("Rating offset")
struct RatingOffsetTests {
    struct Document: Decodable, Sendable {
        let offset: [OffsetCase]
        let applied: [AppliedCase]
        let corrected: [CorrectedCase]
    }

    struct Input: Decodable, Sendable {
        let lifts: [[RatingOffset.Session]]
        let experience: Experience
        let asOf: String
    }

    struct Expected: Decodable, Sendable {
        let offset: RatingOffset
        let applied: Double
    }

    struct OffsetCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let expected: Expected

        var testDescription: String { name }
    }

    struct AppliedCase: Decodable, Sendable {
        let offset: RatingOffset
        let expected: Double
    }

    struct CorrectedCase: Decodable, Sendable {
        let rpe: Double
        let applied: Double
        let expected: Double
    }

    static let loaded = loadFixture("rating-offset", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().offset.count > 4)
    }

    @Test("offsets match rating-offset.json", arguments: document?.offset ?? [])
    func offset(_ testCase: OffsetCase) {
        let input = testCase.input
        let offset = RatingOffset.learn(lifts: input.lifts, experience: input.experience, asOf: input.asOf)
        #expect(offset == testCase.expected.offset)
        #expect(offset.applied == testCase.expected.applied)
    }

    @Test("applied offsets match rating-offset.json")
    func applied() {
        for testCase in Self.document?.applied ?? [] {
            #expect(testCase.offset.applied == testCase.expected)
        }
    }

    @Test("corrected ratings match rating-offset.json")
    func corrected() {
        for testCase in Self.document?.corrected ?? [] {
            #expect(RatingOffset.corrected(testCase.rpe, applied: testCase.applied) == testCase.expected)
        }
    }
}
