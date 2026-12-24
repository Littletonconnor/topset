import Testing

@testable import Training

@Suite("The coach's read")
struct CoachReadTests {
    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: CoachInput
        let expected: [CoachAnswer]

        var testDescription: String { name }
    }

    struct File: Decodable, Sendable {
        let coachRead: [Case]
    }

    static let cases = try? loadFixture("coach-read", as: File.self).get().coachRead

    @Test("the fixture file loads")
    func fixtureLoads() throws {
        #expect(try loadFixture("coach-read", as: File.self).get().coachRead.count > 20)
    }

    @Test("answers match coach-read.json", arguments: cases ?? [])
    func answers(_ testCase: Case) {
        #expect(CoachRead.answers(testCase.input) == testCase.expected)
    }
}
