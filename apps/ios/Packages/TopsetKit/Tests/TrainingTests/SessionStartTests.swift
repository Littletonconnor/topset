import Testing

@testable import Training

@Suite("Session start")
struct SessionStartTests {
    struct Document: Decodable, Sendable {
        let layoff: [LayoffCase]
        let offDay: [OffDayCase]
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

    struct Dates: Decodable, Sendable {
        let last: String
        let today: String
        let age: Int?
    }

    struct LayoffCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let loadLb: Double
        let dates: Dates
        let kit: Kit
        let expected: InSession.Load

        var testDescription: String { name }
    }

    struct Lift: Decodable, Sendable {
        let plannedLb: Double
        let e1rmLb: Double
    }

    struct OffDayCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let lift: Lift
        let firstSet: InSession.Rated
        let kit: Kit
        let expected: InSession.Load?

        var testDescription: String { name }
    }

    static let loaded = loadFixture("session-start", as: Document.self)
    static let document = try? loaded.get()

    @Test("back after more than 4 weeks away, not at 4 weeks")
    func isBack() {
        #expect(SessionStart.isBack(last: "2026-11-01", today: "2026-12-01"))
        #expect(!SessionStart.isBack(last: "2026-11-03", today: "2026-12-01"))
    }

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().layoff.count > 2)
    }

    @Test("layoffs match session-start.json", arguments: document?.layoff ?? [])
    func layoff(_ testCase: LayoffCase) {
        let load = SessionStart.afterLayoff(
            testCase.loadLb, dates: (testCase.dates.last, testCase.dates.today), age: testCase.dates.age,
            kit: testCase.kit.kit)
        #expect(load == testCase.expected)
    }

    @Test("off days match session-start.json", arguments: document?.offDay ?? [])
    func offDay(_ testCase: OffDayCase) {
        let offer = SessionStart.offDayOffer(
            plannedLb: testCase.lift.plannedLb, e1rmLb: testCase.lift.e1rmLb, firstSet: testCase.firstSet,
            kit: testCase.kit.kit)
        #expect(offer == testCase.expected)
    }
}
