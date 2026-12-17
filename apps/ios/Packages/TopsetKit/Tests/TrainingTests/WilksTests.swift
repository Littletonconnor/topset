import Testing

@testable import Training

@Suite("Wilks")
struct WilksTests {
    struct Case: Decodable, Sendable {
        let name: String
        let totalLb: Double
        let bodyweightLb: Double
        let scale: Wilks.Scale
        let expected: Double
    }

    static let cases = loadFixture("wilks", as: Cases<Case>.self)

    @Test("the fixture has cases")
    func hasCases() throws {
        #expect(try !Self.cases.get().cases.isEmpty)
    }

    @Test("scores match the fixture", arguments: (try? cases.get().cases) ?? [])
    func fixtureCase(_ testCase: Case) {
        #expect(
            Wilks.points(testCase.totalLb, bodyweightLb: testCase.bodyweightLb, scale: testCase.scale)
                == testCase.expected, "\(testCase.name)")
    }

    @Test("male and female pick a scale; anything else has none")
    func scales() {
        #expect(Wilks.Scale(sex: "male") == .men)
        #expect(Wilks.Scale(sex: "female") == .women)
        #expect(Wilks.Scale(sex: "other") == nil)
        #expect(Wilks.Scale(sex: nil) == nil)
    }
}
