import Testing

@testable import Training

@Suite("Adherence")
struct AdherenceTests {
    @Test("sessions and sets against the plan match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("adherence")
        #expect(!doc["cases"].items.isEmpty)
        for c in doc["cases"].items {
            let adherence = Adherence(
                planned: try c["planned"].decode(),
                sessions: try c["sessions"].decode(),
                from: c["from"].text,
                to: c["to"].text,
                asOf: c["as_of"].text
            )
            try expectMatch(adherence, c["expected"], c["name"].text)
        }
    }
}
