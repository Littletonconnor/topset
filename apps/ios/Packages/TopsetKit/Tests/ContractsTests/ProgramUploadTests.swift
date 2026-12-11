import Foundation
import Testing

@testable import Contracts

@Suite("Program upload")
struct ProgramUploadTests {
    @Test("decodes the schema's valid ProgramUpload fixture")
    func decodesFixture() throws {
        let data = try ProgramPlanTests.schemaFixture("ProgramUpload/edit-and-skip.json")
        let upload = try WireFormat.decoder().decode(ProgramUpload.self, from: data)
        #expect(upload.status == .active)
        #expect(upload.versions.first?.number == 5)
        #expect(upload.overrides.first?.changes == [.skipExercise(slotKey: "push-a.3")])
        #expect(upload.changes.map(\.action) == [.versionCreated, .overrideAdded])
    }

    @Test("writes every nullable key, as null when empty, because the schema requires each")
    func writesNulls() throws {
        let data = try ProgramPlanTests.schemaFixture("ProgramUpload/edit-and-skip.json")
        let upload = try WireFormat.decoder().decode(ProgramUpload.self, from: data)
        let json = try #require(
            JSONSerialization.jsonObject(with: WireFormat.encoder().encode(upload)) as? [String: Any])
        #expect(json["ended_on"] is NSNull)
        let version = try #require((json["versions"] as? [[String: Any]])?.first)
        #expect(version["reason"] is NSNull)
        #expect(version["proposal_id"] is NSNull)
        let change = try #require((json["changes"] as? [[String: Any]])?.first)
        #expect(change["revert_of"] is NSNull)
        let again = try WireFormat.decoder().decode(ProgramUpload.self, from: WireFormat.encoder().encode(upload))
        #expect(again == upload)
    }

    @Test("decodes a custom exercise as the schema writes one")
    func customExercise() throws {
        let data = try ProgramPlanTests.schemaFixture("CustomExerciseSpec/belt-squat.json")
        let exercise = try WireFormat.decoder().decode(CustomExerciseRecord.self, from: data)
        #expect(exercise.name == "Belt Squat")
        #expect(exercise.loadingType == "machine")
    }
}
