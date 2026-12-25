import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("Topset API: workouts")
struct TopsetAPISessionsTests {
    private func api(_ transport: TopsetAPITests.StubTransport) throws -> TopsetAPI {
        TopsetAPI(baseURL: try #require(TopsetAPITests.base), token: "x", transport: transport)
    }

    @Test(
        "a save names what the phone last saw stored",
        arguments: [(SessionBase.rev(4), "4"), (.none, "none"), (.any, "any")])
    func base(base: SessionBase, text: String) async throws {
        let stub = TopsetAPITests.StubTransport(status: 200, body: #"{"rev":5}"#)
        let rev = try await api(stub).putSession(try TopsetAPITests().session(), base: base)
        #expect(rev == 5)
        #expect(stub.sent.withLock { $0.first?.url?.query() } == "base_rev=\(text)")
    }

    @Test("a server that stores without saying the revision is no failure")
    func noRevision() async throws {
        let stub = TopsetAPITests.StubTransport(status: 204)
        #expect(try await api(stub).putSession(try TopsetAPITests().session()) == nil)
    }

    @Test("a workout changed since the base is a refusal of its own")
    func stale() async throws {
        let body = #"{"error":"stale_base","message":"Another phone changed this workout. Read it first."}"#
        let stub = TopsetAPITests.StubTransport(status: 412, body: body)
        let refusal = APIError.rejected(
            status: TopsetAPI.changedSinceBase, message: "Another phone changed this workout. Read it first.")
        await #expect(throws: refusal) {
            try await api(stub).putSession(try TopsetAPITests().session(), base: .rev(1))
        }
    }

    @Test("reads one workout, and answers nil for one the server lacks")
    func one() async throws {
        let session = try TopsetAPITests().session()
        let body = String(bytes: try WireFormat.encoder().encode(session), encoding: .utf8)
        let found = TopsetAPITests.StubTransport(status: 200, body: try #require(body))
        #expect(try await api(found).session(session.id) == session)
        #expect(try await api(.init(status: 404)).session(session.id) == nil)
    }

    @Test("deleting a session the server never saw still counts")
    func deleteMissing() async throws {
        try await api(.init(status: 404)).deleteSession(SessionID())
    }
}
