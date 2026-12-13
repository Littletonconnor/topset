import Testing

@testable import Training

@Suite("Adherence")
struct AdherenceTests {
    @Test("sessions and sets against the plan match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("adherence")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let adherence = Adherence(
                planned: try testCase["planned"].decode(),
                sessions: try testCase["sessions"].decode(),
                from: testCase["from"].text,
                to: testCase["to"].text,
                asOf: testCase["as_of"].text,
                weekFrom: testCase["week_from"] == .null ? nil : testCase["week_from"].text
            )
            try expectMatch(adherence, testCase["expected"], testCase["name"].text)
        }
    }
}
