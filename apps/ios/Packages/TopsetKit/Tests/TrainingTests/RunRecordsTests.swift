import Testing

@testable import Training

@Suite("Run records")
struct RunRecordsTests {
    struct Document: Decodable, Sendable {
        let runRecords: [RunRecordsCase]
    }

    struct Input: Decodable, Sendable {
        let runs: [RunInput]
        let unit: RunUnit
    }

    struct RunRecordsCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let expected: RunRecords

        var testDescription: String { name }
    }

    static let loaded = loadFixture("run-records", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().runRecords.count > 5)
    }

    @Test("records match run-records.json", arguments: document?.runRecords ?? [])
    func matches(_ testCase: RunRecordsCase) {
        #expect(RunRecords.of(testCase.input.runs, unit: testCase.input.unit) == testCase.expected)
    }

    @Test("pace is seconds per mile or km over the whole run")
    func pace() {
        #expect(RunRecords.pace(metres: 5000, seconds: 1500, unit: .km) == 300)
        #expect(RunRecords.pace(metres: 5000, seconds: nil, unit: .km) == nil)
        #expect(RunUnit(.kilograms) == .km)
    }
}
