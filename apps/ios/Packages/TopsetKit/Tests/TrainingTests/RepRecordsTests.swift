import Testing

@testable import Training

struct RecordsFixtureSet: Decodable, Sendable {
    let loadLb: Double
    let reps: Int
}

struct RecordsFixtureSession: Decodable, Sendable {
    let day: String
    let sets: [RecordsFixtureSet]
}

struct RecordsFixtureBest: Decodable, Sendable {
    let loadLb: Double
    let reps: Int
    let day: String
}

struct RecordsFixtureRow: Decodable, Sendable {
    let reps: Int
    let best: RecordsFixtureBest?
    let estimateLb: Double?
}

@Suite("Records per lift")
struct RepRecordsTests {
    struct Case: Decodable, Sendable {
        let name: String
        let e1rmLb: Double?
        let sessions: [RecordsFixtureSession]
        let expected: [RecordsFixtureRow]
    }

    static let doc = loadFixture("records", as: Cases<Case>.self)
    static var cases: [Case] { (try? doc.get().cases) ?? [] }

    @Test("records.json has cases")
    func hasCases() throws {
        #expect(try !Self.doc.get().cases.isEmpty)
    }

    @Test("every count from 1 to 10 matches the fixture", arguments: cases)
    func fixtureCase(_ testCase: Case) {
        let sessions = testCase.sessions.map { session in
            (day: session.day, sets: session.sets.map { RepRecords.Set(loadLb: $0.loadLb, reps: $0.reps) })
        }
        let rows = RepRecords.rows(sessions, e1rmLb: testCase.e1rmLb)
        #expect(rows.map(\.reps) == testCase.expected.map(\.reps), "\(testCase.name)")
        for (row, expected) in zip(rows, testCase.expected) {
            #expect(row.best?.loadLb == expected.best?.loadLb, "\(testCase.name) \(row.reps)")
            #expect(row.best?.reps == expected.best?.reps, "\(testCase.name) \(row.reps)")
            #expect(row.best?.day == expected.best?.day, "\(testCase.name) \(row.reps)")
            #expect(row.estimateLb == expected.estimateLb, "\(testCase.name) \(row.reps)")
        }
    }
}
