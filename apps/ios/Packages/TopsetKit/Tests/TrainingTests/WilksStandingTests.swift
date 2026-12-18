import Testing

@testable import Training

@Suite("Wilks standing")
struct WilksStandingTests {
    struct Expected: Decodable, Sendable {
        let percent: Int
        let group: WilksStanding.AgeGroup?
        let median: Double
        let top10: Double
        let lifters: Int
    }

    struct Case: Decodable, Sendable {
        let name: String
        let score: Double
        let scale: Wilks.Scale
        let age: Int?
        let expected: Expected
    }

    static let cases = loadFixture("wilks-standing", as: Cases<Case>.self)

    @Test("the fixture has cases")
    func hasCases() throws {
        #expect(try !Self.cases.get().cases.isEmpty)
    }

    @Test("standings match the fixture", arguments: (try? cases.get().cases) ?? [])
    func fixtureCase(_ testCase: Case) {
        let reading = WilksStanding.reading(testCase.score, scale: testCase.scale, age: testCase.age)
        let expected = testCase.expected
        #expect(reading.percent == expected.percent, "\(testCase.name)")
        #expect(reading.group == expected.group, "\(testCase.name)")
        #expect(reading.median == expected.median, "\(testCase.name)")
        #expect(reading.top10 == expected.top10, "\(testCase.name)")
        #expect(reading.lifters == expected.lifters, "\(testCase.name)")
    }

    @Test("a higher score never stands lower")
    func monotonic() {
        for scale in Wilks.Scale.allCases {
            var last = 0
            for score in stride(from: 50.0, through: 600, by: 5) {
                let percent = WilksStanding.reading(score, scale: scale, age: 30).percent
                #expect(percent >= last)
                last = percent
            }
        }
    }

    @Test("every age from 14 has a group, and each group names its ages")
    func groups() {
        #expect(WilksStanding.AgeGroup(age: 13) == nil)
        #expect(WilksStanding.AgeGroup(age: 14) == .ages14to18)
        #expect(WilksStanding.AgeGroup(age: 39) == .ages24to39)
        #expect(WilksStanding.AgeGroup(age: 95) == .ages70up)
        #expect(WilksStanding.AgeGroup.ages24to39.end == 39)
        #expect(WilksStanding.AgeGroup.ages70up.end == nil)
    }
}
