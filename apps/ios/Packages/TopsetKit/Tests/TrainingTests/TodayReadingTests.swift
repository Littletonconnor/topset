import Testing

@testable import Training

@Suite("Today's reading")
struct TodayReadingTests {
    struct Document: Decodable, Sendable {
        let lift: [LiftCase]
        let day: [DayCase]
        let start: [StartCase]
        let backOff: [BackOffCase]
        let backOffWords: [WordsCase]
    }

    struct Kit: Decodable, Sendable {
        let loadingType: LoadingType
        let assisted: Bool

        enum CodingKeys: String, CodingKey { case loadingType, assisted }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            loadingType = try container.decode(LoadingType.self, forKey: .loadingType)
            assisted = try container.decodeIfPresent(Bool.self, forKey: .assisted) ?? false
        }

        var kit: InSession.Kit { InSession.Kit(loadingType, .standard, assisted: assisted) }
    }

    struct LiftCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let set: InSession.Rated
        let e1rmLb: Double?
        let offset: Double?
        let expected: Double?

        var testDescription: String { name }
    }

    struct DayCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let lifts: [TodayReading.Lift]
        let expected: TodayReading.Day

        var testDescription: String { name }
    }

    struct Planned: Decodable, Sendable {
        let plannedLb: Double
        let groups: [String]
    }

    struct StartCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let lift: Planned
        let day: TodayReading.Day
        let kit: Kit
        let expected: InSession.Load

        var testDescription: String { name }
    }

    struct BackOffCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let top: InSession.Rated
        let plan: TodayReading.BackOffPlan
        let kit: Kit
        let expected: Double

        var testDescription: String { name }
    }

    struct WordsCase: Decodable, Sendable {
        let currentLb: Double
        let nextLb: Double
        let expected: InSession.Load?
    }

    static let loaded = loadFixture("today-reading", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().lift.count > 4)
    }

    @Test("lift readings match today-reading.json", arguments: document?.lift ?? [])
    func lift(_ testCase: LiftCase) {
        #expect(
            TodayReading.liftReading(testCase.set, e1rmLb: testCase.e1rmLb, offset: testCase.offset ?? 0)
                == testCase.expected)
    }

    @Test("days match today-reading.json", arguments: document?.day ?? [])
    func day(_ testCase: DayCase) {
        #expect(TodayReading.day(testCase.lifts) == testCase.expected)
    }

    @Test("starts match today-reading.json", arguments: document?.start ?? [])
    func start(_ testCase: StartCase) {
        let load = TodayReading.start(
            plannedLb: testCase.lift.plannedLb, groups: testCase.lift.groups, day: testCase.day, kit: testCase.kit.kit)
        #expect(load == testCase.expected)
    }

    @Test("back-offs match today-reading.json", arguments: document?.backOff ?? [])
    func backOff(_ testCase: BackOffCase) {
        #expect(
            TodayReading.backOffLoad(top: testCase.top, plan: testCase.plan, kit: testCase.kit.kit) == testCase.expected
        )
    }

    @Test("back-off words match today-reading.json")
    func backOffWords() {
        for testCase in Self.document?.backOffWords ?? [] {
            #expect(TodayReading.backOffs(currentLb: testCase.currentLb, nextLb: testCase.nextLb) == testCase.expected)
        }
    }
}
