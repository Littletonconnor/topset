import Testing

@testable import Training

@Suite("Loads")
struct LoadsTests {
    struct Document: Decodable, Sendable {
        let gyms: [String: GymInput]
        let cases: [Case]
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let loadingType: LoadingType
        let gym: String?
        let target: Double
        let mode: Loads.SnapMode
        let expected: Double

        var testDescription: String { name }
    }

    static let loaded = loadFixture("loads", as: Document.self)
    static let document = try? loaded.get()

    @Test("matches loads.json", arguments: document?.cases ?? [])
    func matchesFixture(_ testCase: Case) throws {
        let gym = try #require(testCase.gym.map { Self.document?.gyms[$0] } ?? GymInput.standard)
        #expect(
            Loads.snap(testCase.target, loadingType: testCase.loadingType, gym: gym, mode: testCase.mode)
                == testCase.expected)
    }

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 5)
    }

    @Test("a 45 lb bar with standard plates loads in 5 lb steps")
    func barbellSteps() {
        let loads = Loads.barbellLoads(barLb: 45, platesLb: [45, 35, 25, 10, 5, 2.5])
        #expect(loads.prefix(4) == [45, 50, 55, 60])
    }

    @Test("the next weight up follows the loading type")
    func steps() {
        #expect(Loads.step(for: .barbell) == 5)
        #expect(Loads.step(for: .time) == 0)
        #expect(Loads.step(for: .dumbbell, prescriptionStepLb: 2.5) == 2.5)
    }
}
