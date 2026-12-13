import Testing

@testable import Training

@Suite("In-session loads")
struct InSessionTests {
    struct Document: Decodable, Sendable {
        let warmup: [WarmupCase]
        let setToSet: [SetCase]
    }

    struct Kit: Decodable, Sendable {
        let loadingType: LoadingType
        let gym: GymInput?
    }

    struct WarmupCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let plannedLb: Double
        let warmupRpe: Double?
        let kit: Kit
        let expected: InSession.Load

        var testDescription: String { name }
    }

    struct Target: Decodable, Sendable {
        let reps: Bounds
        let rpe: Bounds
    }

    struct SetInputCase: Decodable, Sendable {
        let loadLb: Double
        let set: InSession.Logged
        let target: Target
        let first: Bool
        let adjustments: Int
        let settled: Bool
    }

    struct SetCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: SetInputCase
        let kit: Kit
        let expected: InSession.Load

        var testDescription: String { name }
    }

    static let loaded = loadFixture("in-session", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().setToSet.count > 5)
    }

    @Test("warm-ups match in-session.json", arguments: document?.warmup ?? [])
    func warmup(_ testCase: WarmupCase) {
        let load = InSession.afterLastWarmup(
            planned: testCase.plannedLb, warmupRpe: testCase.warmupRpe, loadingType: testCase.kit.loadingType,
            gym: testCase.kit.gym ?? .standard)
        #expect(load == testCase.expected)
    }

    @Test("set to set matches in-session.json", arguments: document?.setToSet ?? [])
    func setToSet(_ testCase: SetCase) {
        let input = testCase.input
        let load = InSession.nextSetLoad(
            after: input.set, target: (input.target.reps, input.target.rpe),
            progress: InSession.Progress(
                loadLb: input.loadLb, first: input.first, adjustments: input.adjustments, settled: input.settled),
            kit: (testCase.kit.loadingType, testCase.kit.gym ?? .standard))
        #expect(load == testCase.expected)
    }
}
