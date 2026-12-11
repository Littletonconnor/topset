import Foundation
import Testing

@testable import Contracts

@Suite("Program plan")
struct ProgramPlanTests {
    /// A fixture from packages/schema/fixtures/valid, which Zod also parses.
    static func schemaFixture(_ path: String) throws -> Data {
        let root = URL(filePath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent()  // ContractsTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // TopsetKit
            .deletingLastPathComponent()  // Packages
            .deletingLastPathComponent()  // ios
            .deletingLastPathComponent()  // apps
            .deletingLastPathComponent()  // repository root
        return try Data(contentsOf: root.appending(path: "packages/schema/fixtures/valid/\(path)"))
    }

    private struct VersionBody: Decodable {
        let weeks: Int
        let deload: PlanDeload?
        let progression: PlanProgression
        let days: [ProgramDay]
    }

    @Test("decodes the days of the schema's valid ProgramVersion fixture")
    func decodesVersionFixture() throws {
        let data = try Self.schemaFixture("ProgramVersion/upper-lower-v4.json")
        let version = try WireFormat.decoder().decode(VersionBody.self, from: data)
        #expect(version.weeks == 8)
        #expect(version.deload?.weeks == [6])
        #expect(version.progression == .double(missLimit: 2, missAction: .hold))
        let bench = version.days.first?.prescriptions.first
        #expect(bench?.slotKey == "push-a.1")
        #expect(bench?.target == .load(lb: 185))
        #expect(bench?.reps == WireRange(min: 6, max: 8))
        #expect(bench?.restSeconds == 150)
        #expect(version.days.first?.weekday == .wed)
    }

    @Test("a day round-trips with every nullable key written")
    func roundTrips() throws {
        let data = try Self.schemaFixture("ProgramVersion/upper-lower-v4.json")
        let days = try WireFormat.decoder().decode(VersionBody.self, from: data).days
        let encoded = try WireFormat.encoder().encode(days)
        #expect(try WireFormat.decoder().decode([ProgramDay].self, from: encoded) == days)
        let first = try JSONSerialization.jsonObject(with: encoded) as? [[String: Any]]
        let prescription = (first?.first?["prescriptions"] as? [[String: Any]])?.first
        #expect(prescription?.keys.contains("superset") == true)
        #expect(prescription?.keys.contains("step_lb") == true)
    }

    @Test("a spec's prescription without a slot key or defaults still decodes")
    func decodesSpecDefaults() throws {
        let json = """
            {"exercise_id": "lateral-raise", "sets": 3, "reps": {"min": 12, "max": 15}, "target": {"kind": "rpe"}}
            """
        let prescription = try WireFormat.decoder().decode(Prescription.self, from: Data(json.utf8))
        #expect(prescription.slotKey == "")
        #expect(prescription.scheme == .straight)
        #expect(prescription.warmups == .auto)
        #expect(prescription.target == .rpe)
    }

    @Test("weekdays sort Monday first")
    func weekdays() {
        #expect(Weekday.mon < Weekday.sun)
        #expect(Weekday.wed.number == 3)
        #expect(Weekday.sat.short == "Sat")
    }
}
