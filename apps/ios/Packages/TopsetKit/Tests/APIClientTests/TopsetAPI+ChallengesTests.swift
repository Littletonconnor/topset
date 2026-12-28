import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The challenge routes.
extension TopsetAPITests {
    @Test("starting a challenge PUTs its spec at its own id")
    func startChallenge() async throws {
        let body = """
            {"id":"chl_1","kind":"week","exercise_id":null,"starts_on":"2026-12-15","ends_on":"2026-12-20",
            "state":"invited","invited_by":"ath_1","can_pause":false,"members":[]}
            """
        let transport = StubTransport(status: 200, body: body)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let spec = ChallengeSpecRecord(id: "chl_1", kind: .week, friendIDs: ["ath_2"], starts: .now)
        let started = try await api.startChallenge(spec)
        #expect(started.state == .invited)
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/friends/challenges/chl_1")
        #expect(
            request.value(forHTTPHeaderField: "X-Topset-Knows") == "minutes,several,games,feats,automatic",
            "or the server leaves out all cardio and challenges with several friends")
    }

    @Test("a play is POSTed to its challenge")
    func playChallenge() async throws {
        let body = """
            {"id":"chl_1","kind":"ball","exercise_id":null,"starts_on":"2026-12-21","ends_on":"2026-12-27",
            "state":"running","invited_by":"ath_1","can_pause":true,"members":[]}
            """
        let transport = StubTransport(status: 200, body: body)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        #expect(try await api.playChallenge("chl_1", .toss(to: "ath_2")).kind == .ball)
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/v1/friends/challenges/chl_1/play")
    }

    @Test("a go is POSTed too, and one that no longer counts is done with")
    func sendGo() async throws {
        let transport = StubTransport(status: 409, body: #"{"error":"not_allowed"}"#)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.sendGo(ChallengeGo(.add, amount: 20), in: "chl_1")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.url?.path() == "/v1/friends/challenges/chl_1/play")
    }

    @Test("pausing a challenge that already ended counts as done")
    func pauseEnded() async throws {
        let transport = StubTransport(status: 409, body: #"{"error":"not_allowed"}"#)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.pauseChallenge("chl_1")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.url?.path() == "/v1/friends/challenges/chl_1/pause")
    }
}
