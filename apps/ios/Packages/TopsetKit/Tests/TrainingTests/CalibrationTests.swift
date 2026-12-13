import Testing

@testable import Training

@Suite("Calibration")
struct CalibrationTests {
    struct Document: Decodable, Sendable {
        let exercises: [String: CalibrationExercise]
        let cases: [Case]
    }

    struct Target: Decodable, Sendable {
        let reps: Int
        let rpe: Double
    }

    struct Expected: Decodable, Sendable {
        let calibration: Calibration
        let loadLb: Double
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let lifter: CalibrationLifter
        let asOf: String
        let histories: [String: [Exposure]]
        let id: String
        let target: Target
        let expected: Expected

        var testDescription: String { name }
    }

    static let loaded = loadFixture("calibration", as: Document.self)
    static let document = try? loaded.get()

    @Test("the fixture loads")
    func fixtureLoads() throws {
        _ = try Self.loaded.get()
    }

    @Test("matches calibration.json", arguments: document?.cases ?? [])
    func matches(_ testCase: Case) throws {
        let exercises = try #require(Self.document).exercises
        let found = Calibrate.many(
            [testCase.id], context: CalibrationContext(lifter: testCase.lifter, asOf: testCase.asOf),
            histories: testCase.histories,
            exercise: { exercises[$0] })
        let calibration = try #require(found[testCase.id])
        #expect(calibration == testCase.expected.calibration)
        let exercise = try #require(exercises[testCase.id])
        let load = Calibrate.load(
            calibration, target: (testCase.target.reps, testCase.target.rpe), exercise: exercise, gym: .standard)
        #expect(load == testCase.expected.loadLb)
    }

    @Test("an unknown id gives nothing")
    func unknown() {
        let lifter = CalibrationLifter(experience: .new, sex: nil, bodyweightLb: nil, nearFailureSessions: 0)
        let context = CalibrationContext(lifter: lifter, asOf: "2026-12-01")
        #expect(Calibrate.many(["nope"], context: context, histories: [:], exercise: { _ in nil }).isEmpty)
    }

    @Test("incline takes its first guess from bench")
    func liftsFrom() {
        #expect(CalibrationPriors.liftsFrom("barbell-bench-press").contains("incline-barbell-bench-press"))
    }
}
