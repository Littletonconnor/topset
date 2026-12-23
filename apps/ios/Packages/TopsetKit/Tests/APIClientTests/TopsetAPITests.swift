import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("Topset API")
struct TopsetAPITests {
    /// Answers every request with one status and remembers what it was sent.
    final class StubTransport: HTTPTransport {
        let status: Int
        let body: Data
        let sent = Mutex<[URLRequest]>([])

        init(status: Int, body: String = "") {
            self.status = status
            self.body = Data(body.utf8)
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            sent.withLock { $0.append(request) }
            let url = request.url ?? URL(filePath: "/")
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            guard let response else { throw APIError.notHTTP }
            return (body, response)
        }
    }

    struct Offline: HTTPTransport {
        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            throw URLError(.notConnectedToInternet)
        }
    }

    struct Stopped: HTTPTransport {
        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            throw URLError(.cancelled)
        }
    }

    static let base = URL(string: "https://api.example.test")

    func session() throws -> SessionRecord {
        let athlete = try #require(AthleteID(rawValue: "ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ"))
        let now = Date(timeIntervalSince1970: 1_796_000_000)
        return SessionRecord(
            id: SessionID(),
            meta: RowMeta(athleteId: athlete, createdAt: now, updatedAt: now, rev: 1),
            name: "Workout",
            status: .completed,
            localDate: "2026-12-11",
            tz: "America/Chicago",
            startedAt: now,
            endedAt: now,
            note: nil,
            exercises: []
        )
    }

    @Test("PUT sends the whole session with the bearer token")
    func put() async throws {
        let stub = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "dev_token", transport: stub)
        let record = try session()
        try await api.putSession(record)
        let request = try #require(stub.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/sessions/\(record.id.rawValue)")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer dev_token")
        #expect(request.httpBody.map { $0.isEmpty } == false)
    }

    @Test("401 asks for sign-in and is not retried")
    func unauthorized() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 401))
        await #expect(throws: APIError.unauthorized) { try await api.putSession(try session()) }
    }

    @Test("400 is a permanent refusal with the server's message")
    func rejected() async throws {
        let body = #"{"error":"invalid_input","message":"Send a whole Session."}"#
        let api = TopsetAPI(
            baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 400, body: body))
        await #expect(throws: APIError.rejected(status: 400, message: "Send a whole Session.")) {
            try await api.putSession(try session())
        }
    }

    @Test("5xx and no network are worth retrying")
    func retryable() async throws {
        let base = try #require(Self.base)
        let busy = TopsetAPI(baseURL: base, token: "x", transport: StubTransport(status: 503))
        await #expect(throws: APIError.unavailable(status: 503)) { try await busy.putSession(try session()) }
        let offline = TopsetAPI(baseURL: base, token: "x", transport: Offline())
        await #expect(throws: APIError.unavailable(status: nil)) { try await offline.putSession(try session()) }
        #expect(APIError.unavailable(status: nil).isRetryable)
    }

    @Test("a request stopped on purpose is a cancellation, not offline")
    func stopped() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: Stopped())
        await #expect(throws: CancellationError.self) { try await api.putSession(try session()) }
    }

    @Test("deleting a session the server never saw still counts")
    func deleteMissing() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 404))
        try await api.deleteSession(SessionID())
    }

    @Test("lists pending proposals")
    func listsProposals() async throws {
        let root = URL(filePath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let fixture = try String(
            contentsOf: root.appending(path: "packages/schema/fixtures/valid/Proposal/swap-incline.json"),
            encoding: .utf8)
        let transport = StubTransport(status: 200, body: #"{"proposals":["# + fixture + "]}")
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let drafts = try await api.proposals()
        #expect(drafts.proposals.first?.author.name == "Claude")
        let url = transport.sent.withLock { $0.first?.url?.absoluteString }
        #expect(url == "https://api.example.test/v1/proposals?status=pending")
    }

    @Test("rejecting sends the note, or null")
    func rejectsWithNote() async throws {
        let transport = StubTransport(status: 200, body: "{}")
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let id = ProposalID()
        try await api.rejectProposal(id)
        let request = transport.sent.withLock { $0.first }
        #expect(request?.httpMethod == "POST")
        #expect(request?.url?.path() == "/v1/proposals/\(id.rawValue)/reject")
        #expect(request?.httpBody.map { String(decoding: $0, as: UTF8.self) } == #"{"note":null}"#)
    }

    @Test("accepting a draft that is no longer pending is a refusal")
    func acceptConflict() async throws {
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: StubTransport(status: 409))
        await #expect(throws: APIError.rejected(status: 409, message: nil)) {
            try await api.acceptProposal(ProposalID())
        }
    }

    @Test("sends Health metrics as one batch")
    func savesMetrics() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let metric = MetricRecord(type: .hrvMs, value: 48, measuredAt: .now, localDate: "2026-12-11")
        try await api.saveMetrics(MetricBatchRecord(metrics: [metric]))
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/v1/metrics")
        #expect(request.httpBody.map { String(decoding: $0, as: UTF8.self).contains("hrv_ms:2026-12-11") } == true)
    }

    @Test("accepting and rejecting send the phone's ids")
    func decisionIDs() async throws {
        let transport = StubTransport(status: 200, body: "{}")
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let change = ChangeID()
        let version = VersionID()
        try await api.acceptProposal(ProposalID(), ids: DecisionIDs(changeID: change, versionID: version))
        try await api.rejectProposal(ProposalID(), changeID: change)
        let bodies = transport.sent.withLock { $0.map { $0.httpBody.map { String(decoding: $0, as: UTF8.self) } } }
        #expect(bodies.first == #"{"change_id":"\#(change.rawValue)","version_id":"\#(version.rawValue)"}"#)
        #expect(bodies.last == #"{"change_id":"\#(change.rawValue)","note":null}"#)
    }
}
