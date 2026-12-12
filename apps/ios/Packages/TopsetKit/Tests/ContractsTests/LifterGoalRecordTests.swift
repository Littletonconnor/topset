import Foundation
import Testing

@testable import Contracts

@Suite("Lifter goal record")
struct LifterGoalRecordTests {
    @Test("reads the schema's goal and sends it back with explicit nulls")
    func roundTrip() throws {
        let url = HomeLayoutRecordTests.schemaFixtures.appending(path: "LifterGoal/example.json")
        let goal = try WireFormat.decoder().decode(LifterGoalRecord.self, from: try Data(contentsOf: url))
        var undated = goal
        undated.by = nil
        let json = String(decoding: try WireFormat.encoder().encode(undated), as: UTF8.self)
        #expect(json.contains(#""by":null"#))
        #expect(try WireFormat.decoder().decode(LifterGoalRecord.self, from: Data(json.utf8)) == undated)
    }
}
