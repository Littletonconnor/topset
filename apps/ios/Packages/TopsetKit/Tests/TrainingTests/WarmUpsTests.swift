import Testing

@testable import Training

@Suite("Warm-ups")
struct WarmUpsTests {
    struct Document: Decodable, Sendable {
        let cases: [Case]
        let floor: [Floor]
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let workingLb: Double
        let reps: Int
        let loadingType: LoadingType
        let tracking: Tracking
        let mechanic: Mechanic
        let fromFloor: Bool
        let warm: Bool
        let calibrating: Bool
        let expected: [WarmUps.Set]

        var testDescription: String { name }
    }

    struct Floor: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let id: String
        let movementPattern: String
        let loadingType: LoadingType
        let expected: Bool

        var testDescription: String { name }
    }

    static let loaded = loadFixture("warmups", as: Document.self)
    static let document = try? loaded.get()

    @Test("matches warmups.json", arguments: document?.cases ?? [])
    func matchesFixture(_ testCase: Case) {
        let input = WarmUps.Input(
            workingLb: testCase.workingLb, reps: testCase.reps, loadingType: testCase.loadingType,
            tracking: testCase.tracking, mechanic: testCase.mechanic, fromFloor: testCase.fromFloor,
            warm: testCase.warm, calibrating: testCase.calibrating)
        #expect(WarmUps.sets(input, gym: .standard) == testCase.expected)
    }

    @Test("floor lifts match warmups.json", arguments: document?.floor ?? [])
    func floorLifts(_ testCase: Floor) {
        let floor = WarmUps.startsFromFloor(
            id: testCase.id, movementPattern: testCase.movementPattern, loadingType: testCase.loadingType)
        #expect(floor == testCase.expected)
    }

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 10)
    }
}
