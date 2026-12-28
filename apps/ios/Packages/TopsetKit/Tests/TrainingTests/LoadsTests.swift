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

    @Test("a kilogram gym snaps to whole kilogram plate loads")
    func kilograms() {
        let kg = WeightUnit.kilograms
        let gym = kg.standardGym
        let snapped = Loads.snap(kg.toPounds(61), loadingType: .barbell, gym: gym)
        #expect(loadText(snapped, unit: kg) == "60")
        let fractional = Loads.snap(kg.toPounds(63), loadingType: .barbell, gym: gym)
        #expect(loadText(fractional, unit: kg) == "62.5")
        let dumbbell = Loads.snap(kg.toPounds(13), loadingType: .dumbbell, gym: gym)
        #expect(loadText(dumbbell, unit: kg) == "12")
        let machine = Loads.snap(kg.toPounds(41), loadingType: .machine, gym: gym)
        #expect(loadText(machine, unit: kg) == "40")
        #expect(gym.quarterLb == kg.quarterInPounds)
        #expect(GymInput.standard.quarterLb == 0.25)
    }

    @Test("the next weight up follows the loading type")
    func steps() {
        #expect(Loads.step(for: .barbell) == 5)
        #expect(Loads.step(for: .time) == 0)
        #expect(Loads.step(for: .dumbbell, prescriptionStepLb: 2.5) == 2.5)
    }

    @Test("the next load up is one the gym has, and there is none past the end of the rack")
    func next() {
        #expect(Loads.next(after: 190, step: 5, loadingType: .barbell, gym: .standard) == 195)
        let heaviest = GymInput.standard.dumbbells.maxLb
        #expect(Loads.next(after: heaviest, step: 5, loadingType: .dumbbell, gym: .standard) == nil)
    }
}
