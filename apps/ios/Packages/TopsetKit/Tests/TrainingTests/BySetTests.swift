import Testing

@testable import Training

@Suite("A weight for each set")
struct BySetTests {
    struct Document: Decodable, Sendable {
        let heaviest: [Heaviest]
        let resized: [Resized]
        let shifted: [Shifted]
        let loads: [Loaded]
    }

    struct Heaviest: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let sets: [BySet.Dose]
        let expected: BySet.Dose

        var testDescription: String { name }
    }

    struct Resized: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let sets: [BySet.Dose]
        let count: Int
        let expected: [BySet.Dose]

        var testDescription: String { name }
    }

    struct Shifted: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let sets: [BySet.Dose]
        let points: Double
        let moreReps: Double
        let expected: [BySet.Dose]

        var testDescription: String { name }
    }

    struct Loaded: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let sets: [BySet.Dose]
        let topLb: Double
        let maxLb: Double?
        let loadingType: LoadingType
        let expected: [Double]

        var testDescription: String { name }
    }

    static let loaded = loadFixture("by-set", as: Document.self)
    static let document = try? loaded.get()

    @Test("the fixture loads")
    func fixtureLoads() throws {
        #expect(try !Self.loaded.get().loads.isEmpty)
    }

    @Test("the heaviest set stands for the lift", arguments: document?.heaviest ?? [])
    func heaviest(_ row: Heaviest) {
        #expect(BySet.heaviest(row.sets) == row.expected)
    }

    @Test("another count of sets", arguments: document?.resized ?? [])
    func resized(_ row: Resized) {
        #expect(BySet.resized(row.sets, to: row.count) == row.expected)
    }

    @Test("a lighter week of a ramping program", arguments: document?.shifted ?? [])
    func shifted(_ row: Shifted) {
        #expect(BySet.shifted(row.sets, points: row.points, moreReps: row.moreReps) == row.expected)
    }

    @Test("each set's weight today", arguments: document?.loads ?? [])
    func loads(_ row: Loaded) {
        let weights = BySet.Weights(topLb: row.topLb, loadingType: row.loadingType, gym: .standard, maxLb: row.maxLb)
        #expect(BySet.loads(row.sets, at: weights) == row.expected)
    }
}
