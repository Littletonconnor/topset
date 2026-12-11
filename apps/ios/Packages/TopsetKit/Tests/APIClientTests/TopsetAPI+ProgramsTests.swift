import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Programs and undo.
extension TopsetAPITests {
    @Test("undo posts the undo's own id to the change it undoes")
    func undo() async throws {
        let transport = StubTransport(status: 200, body: "{}")
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let change = ChangeID()
        let undo = ChangeID()
        try await api.undoChange(change, undoID: undo)
        let request = transport.sent.withLock { $0.first }
        #expect(request?.url?.path() == "/v1/changes/\(change.rawValue)/undo")
        #expect(request?.httpBody.map { String(decoding: $0, as: UTF8.self) } == #"{"change_id":"\#(undo.rawValue)"}"#)
    }

    @Test("PUT sends a program to its own path and expects 204")
    func putProgram() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let upload = ProgramUpload(
            id: ProgramID(), name: "Upper / Lower", goal: "muscle", status: .active, startedOn: "2026-11-30",
            endedOn: nil, origin: .built, versions: [], overrides: [], changes: [])
        try await api.putProgram(upload)
        let request = transport.sent.withLock { $0.first }
        #expect(request?.httpMethod == "PUT")
        #expect(request?.url?.path() == "/v1/programs/\(upload.id.rawValue)")
    }

    @Test("lists programs as the server sends them")
    func listsPrograms() async throws {
        let body = #"""
            {"programs":[{"program":{"id":"prg_01JCX8T4Q9M2W7D1B5R6K3N0PZ","name":"Upper / Lower","goal":"muscle",
            "status":"active","started_on":"2026-11-30","ended_on":null,"origin":"built",
            "current_version_id":"ver_01JD3M8R5T7V9X1Z3B5D7F9H1K","created_at":"2026-11-18T19:40:00Z"},
            "versions":[{"id":"ver_01JD3M8R5T7V9X1Z3B5D7F9H1K","number":1,"parent_version_id":null,"weeks":8,
            "deload":null,"progression":{"kind":"fixed"},"effective_from_week":1,"reason":null,"proposal_id":null,
            "edited_by_user":false,"days":[],"created_at":"2026-11-18T19:40:00Z"}],"overrides":[]}]}
            """#
        let api = TopsetAPI(
            baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 200, body: body))
        let programs = try await api.programs()
        #expect(programs.first?.program.name == "Upper / Lower")
        #expect(programs.first?.versions.first?.progression == .fixed)
    }
}
