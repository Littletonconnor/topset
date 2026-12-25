import Foundation
import Testing

@testable import Contracts

@Suite("What counts as the same workout")
struct SessionRecordTrainedTests {
    let session: SessionRecord

    init() throws {
        session = try WireFormat.decoder().decode(SessionRecord.self, from: SessionRecordTests.schemaFixture())
    }

    @Test("who wrote it, its revision and its plan don't matter; a rep does")
    func trained() {
        var other = session
        other.meta.rev += 5
        other.exercises[0].prescribed = nil
        #expect(other.trained == session.trained)
        other.exercises[0].sets[0].reps = 1
        #expect(other.trained != session.trained)
        #expect(other.liftsChanged(from: session) == [session.exercises[0].exerciseId])
        #expect(session.liftsChanged(from: session).isEmpty)
    }

    @Test("a workout finished elsewhere changes every lift in it")
    func finished() {
        var running = session
        running.status = .inProgress
        #expect(session.liftsChanged(from: running) == Set(session.exercises.map(\.exerciseId)))
    }

    @Test("a time down to the millisecond compares equal to what the server hands back")
    func asSent() throws {
        var precise = session
        precise.exercises[0].sets[0].completedAt = Date(timeIntervalSince1970: 1_800_000_000.437)
        let sent = try precise.asSent()
        #expect(sent.exercises[0].sets[0].completedAt == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(try sent.asSent().trained == sent.trained)
    }
}
