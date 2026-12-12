import Foundation
import Testing

@testable import Contracts

@Suite("Program version record")
struct ProgramVersionRecordTests {
    @Test("reads who made a version the server holds, and never sends it back")
    func readsTheAuthor() throws {
        let data = try ProgramPlanTests.schemaFixture("ProgramVersion/upper-lower-v4.json")
        let version = try WireFormat.decoder().decode(ProgramVersionRecord.self, from: data)
        #expect(version.createdBy?.kind == .ai)
        #expect(version.createdBy?.name == "Claude")
        let json = try #require(
            JSONSerialization.jsonObject(with: WireFormat.encoder().encode(version)) as? [String: Any])
        #expect(json["created_by"] == nil)
    }
}
