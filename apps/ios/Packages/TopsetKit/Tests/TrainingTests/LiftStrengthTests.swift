import Testing

@testable import Training

@Suite("Lift strength")
struct LiftStrengthTests {
    struct Case: Decodable, Sendable {
        let name: String
        let today: String
        let days: [LiftStrength.Day]
        let levelSet: LiftStrength.LevelSet?
        let gainPct: Double?
        let gainLb: Double?
    }

    struct Fixture: Decodable, Sendable { let cases: [Case] }

    static let fixture = loadFixture("lift-strength", as: Fixture.self)

    @Test("the fixture has cases")
    func hasCases() throws { #expect(try !Self.fixture.get().cases.isEmpty) }

    @Test("the level's set and the 12-week gain match the fixture", arguments: (try? fixture.get().cases) ?? [])
    func figures(_ testCase: Case) {
        #expect(LiftStrength.levelSet(testCase.days, today: testCase.today) == testCase.levelSet, "\(testCase.name)")
        #expect(LiftStrength.gainPercent(testCase.days, today: testCase.today) == testCase.gainPct, "\(testCase.name)")
        #expect(LiftStrength.gainPounds(testCase.days, today: testCase.today) == testCase.gainLb, "\(testCase.name)")
    }
}
