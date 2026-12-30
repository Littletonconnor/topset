import Testing

@testable import Training

@Suite("Lift levels")
struct LiftLevelTests {
    struct Thresholds: Decodable, Sendable {
        let name: String
        let liftId: String
        let scale: LiftLevel.Scale
        let bodyweightLb: Double
        let age: Int?
        let expected: [Double]?
    }

    struct Levels: Decodable, Sendable {
        let name: String
        let liftId: String
        let e1rmLb: Double
        let scale: LiftLevel.Scale
        let bodyweightLb: Double
        let age: Int?
        let previous: LiftLevel.Level?
        let expected: LiftLevel.Reading?
    }

    struct Fixture: Decodable, Sendable {
        let thresholds: [Thresholds]
        let levels: [Levels]
    }

    static let cases = loadFixture("lift-levels", as: Fixture.self)

    @Test("the fixture has cases")
    func hasCases() throws {
        let all = try Self.cases.get()
        #expect(!all.thresholds.isEmpty && !all.levels.isEmpty)
    }

    @Test("thresholds match the fixture", arguments: (try? cases.get().thresholds) ?? [])
    func thresholds(_ testCase: Thresholds) {
        let lifter = LiftLevel.Lifter(scale: testCase.scale, bodyweightLb: testCase.bodyweightLb, age: testCase.age)
        #expect(LiftLevel.thresholds(testCase.liftId, lifter: lifter) == testCase.expected, "\(testCase.name)")
    }

    @Test("levels match the fixture", arguments: (try? cases.get().levels) ?? [])
    func levels(_ testCase: Levels) {
        let lifter = LiftLevel.Lifter(scale: testCase.scale, bodyweightLb: testCase.bodyweightLb, age: testCase.age)
        let reading = LiftLevel.reading(
            testCase.liftId, e1rmLb: testCase.e1rmLb, lifter: lifter, previous: testCase.previous)
        #expect(reading == testCase.expected, "\(testCase.name)")
    }

    @Test("male and female pick a scale; anything else has none")
    func scales() {
        #expect(LiftLevel.Scale(sex: "male") == .men)
        #expect(LiftLevel.Scale(sex: "female") == .women)
        #expect(LiftLevel.Scale(sex: "other") == nil)
        #expect(LiftLevel.Scale(sex: nil) == nil)
    }

    @Test("no age adjustment under 40")
    func ages() {
        #expect(LiftLevel.ageMultiple(nil) == 1)
        #expect(LiftLevel.ageMultiple(22) == 1)
        #expect(LiftLevel.ageMultiple(60) == 1.34)
    }
}
