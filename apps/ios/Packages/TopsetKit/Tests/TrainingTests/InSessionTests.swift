import Testing

@testable import Training

@Suite("In-session loads")
struct InSessionTests {
    struct Document: Decodable, Sendable {
        let setToSet: [SetCase]
    }

    struct Kit: Decodable, Sendable {
        let loadingType: LoadingType
        let gym: GymInput?
        let assisted: Bool

        enum CodingKeys: String, CodingKey { case loadingType, gym, assisted }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            loadingType = try container.decode(LoadingType.self, forKey: .loadingType)
            gym = try container.decodeIfPresent(GymInput.self, forKey: .gym)
            assisted = try container.decodeIfPresent(Bool.self, forKey: .assisted) ?? false
        }

        var kit: InSession.Kit { InSession.Kit(loadingType, gym ?? .standard, assisted: assisted) }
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
        let learning: Bool
        let adjustments: Int
        let settled: Bool
        let ratingOffset: Double?
    }

    struct SetCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: SetInputCase
        let kit: Kit
        let expected: InSession.Next

        var testDescription: String { name }
    }

    static let loaded = loadFixture("in-session", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().setToSet.count > 5)
    }

    @Test("set to set matches in-session.json", arguments: document?.setToSet ?? [])
    func setToSet(_ testCase: SetCase) {
        let input = testCase.input
        let load = InSession.nextSetLoad(
            after: input.set, target: (input.target.reps, input.target.rpe),
            progress: InSession.Progress(
                loadLb: input.loadLb, first: input.first, learning: input.learning, adjustments: input.adjustments,
                settled: input.settled,
                ratingOffset: input.ratingOffset ?? 0),
            kit: testCase.kit.kit)
        #expect(load == testCase.expected)
    }
}
