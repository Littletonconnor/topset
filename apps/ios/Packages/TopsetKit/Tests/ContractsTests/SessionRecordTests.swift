import Foundation
import Testing

@testable import Contracts

@Suite("Session record")
struct SessionRecordTests {
    /// The schema package's own valid Session fixture, which Zod also parses.
    static func schemaFixture() throws -> Data {
        let root = URL(filePath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent()  // ContractsTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // TopsetKit
            .deletingLastPathComponent()  // Packages
            .deletingLastPathComponent()  // ios
            .deletingLastPathComponent()  // apps
            .deletingLastPathComponent()  // repository root
        return try Data(contentsOf: root.appending(path: "packages/schema/fixtures/valid/Session/push-a-week-3.json"))
    }

    @Test("decodes the schema's valid Session fixture")
    func decodesFixture() throws {
        let session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        #expect(session.name == "Push A")
        #expect(session.status == .completed)
        #expect(session.exercises.first?.exerciseId == "barbell-bench-press")
        #expect(session.exercises.first?.sets.first?.type == .warmup)
        #expect(session.exercises.first?.prescribed?.reps == WireRange(min: 6, max: 8))
    }

    @Test("encodes every key the schema reads, nulls included")
    func encodesEveryKey() throws {
        let original = try JSONSerialization.jsonObject(with: Self.schemaFixture()) as? [String: Any]
        let session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        let encoded = try JSONSerialization.jsonObject(with: WireFormat.encoder().encode(session)) as? [String: Any]
        #expect(Set(encoded?.keys.map { $0 } ?? []) == Set(original?.keys.map { $0 } ?? []))
        let set = (encoded?["exercises"] as? [[String: Any]])?.first.flatMap { ($0["sets"] as? [[String: Any]])?.first }
        let originalSet = (original?["exercises"] as? [[String: Any]])?.first.flatMap {
            ($0["sets"] as? [[String: Any]])?.first
        }
        #expect(Set(set?.keys.map { $0 } ?? []) == Set(originalSet?.keys.map { $0 } ?? []))
        #expect(set?["rpe"] is NSNull)
    }

    @Test("round-trips without losing anything the app keeps")
    func roundTrip() throws {
        let session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        let again = try WireFormat.decoder().decode(SessionRecord.self, from: WireFormat.encoder().encode(session))
        #expect(again == session)
    }

    @Test("sends a superset's letter, and null for a lift on its own")
    func superset() throws {
        var session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        #expect(try Self.firstExercise(session)?["superset"] is NSNull)
        session.exercises[0].superset = "A"
        #expect(try Self.firstExercise(session)?["superset"] as? String == "A")
        let again = try WireFormat.decoder().decode(SessionRecord.self, from: WireFormat.encoder().encode(session))
        #expect(again.exercises.first?.superset == "A")
    }

    @Test("keeps each lift's program slot both ways, and sends null for one added on the fly")
    func slotKey() throws {
        var session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        #expect(session.exercises.first?.slotKey == "push-a.1")
        #expect(try Self.firstExercise(session)?["slot_key"] as? String == "push-a.1")
        session.exercises[0].slotKey = nil
        #expect(try Self.firstExercise(session)?["slot_key"] is NSNull)
    }

    @Test("sends a hold's seconds and a carry's metres")
    func measures() throws {
        var session = try WireFormat.decoder().decode(SessionRecord.self, from: Self.schemaFixture())
        session.exercises[0].sets[0].reps = nil
        session.exercises[0].sets[0].durationS = 45
        session.exercises[0].sets[0].distanceM = 36.576
        let set = try Self.firstExercise(session).flatMap { ($0["sets"] as? [[String: Any]])?.first }
        #expect(set?["duration_s"] as? Double == 45)
        #expect(set?["distance_m"] as? Double == 36.576)
        let again = try WireFormat.decoder().decode(SessionRecord.self, from: WireFormat.encoder().encode(session))
        #expect(again.exercises.first?.sets.first?.durationS == 45)
        #expect(again.exercises.first?.sets.first?.distanceM == 36.576)
    }

    private static func firstExercise(_ session: SessionRecord) throws -> [String: Any]? {
        let encoded = try JSONSerialization.jsonObject(with: WireFormat.encoder().encode(session)) as? [String: Any]
        return (encoded?["exercises"] as? [[String: Any]])?.first
    }

    @Test("reads instants with fractional seconds too")
    func fractionalSeconds() throws {
        let json = Data(#"["2026-12-02T19:02:11.250Z", "2026-12-02T19:02:11Z"]"#.utf8)
        let dates = try WireFormat.decoder().decode([Date].self, from: json)
        #expect(dates.count == 2)
        #expect(abs(dates[0].timeIntervalSince(dates[1]) - 0.25) < 0.001)
    }
}
