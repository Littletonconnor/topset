import Testing

@testable import Training

@Suite("A week to change nothing")
struct CoachSteadyTests {
    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: CoachInput
        let expected: CoachSteady?

        var testDescription: String { name }
    }

    struct File: Decodable, Sendable {
        let coachSteady: [Case]
    }

    static let cases = try? loadFixture("coach-read", as: File.self).get().coachSteady

    @Test("the fixture file loads")
    func fixtureLoads() throws {
        #expect(try loadFixture("coach-read", as: File.self).get().coachSteady.count > 5)
    }

    @Test("answers match coach-read.json", arguments: cases ?? [])
    func answers(_ testCase: Case) {
        #expect(CoachSteady(testCase.input) == testCase.expected)
    }
}
