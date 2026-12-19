import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The Friends routes.
extension TopsetAPITests {
    @Test("accepting a friend link POSTs to its code and reads the new friend")
    func acceptFriend() async throws {
        let body = #"{"athlete_id":"ath_2","display_name":"Ben","me":false,"friends_since":null,"week":null}"#
        let transport = StubTransport(status: 200, body: body)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let friend = try await api.acceptFriendInvite(code: "X24DFTPTWY")
        #expect(friend.displayName == "Ben")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/v1/friends/invites/X24DFTPTWY")
    }

    @Test("the sharing switches PUT all four")
    func putSharing() async throws {
        let transport = StubTransport(status: 204)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.putFriendSharing(.defaults)
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        let sent = try #require(request.httpBody.map { String(decoding: $0, as: UTF8.self) })
        #expect(sent == #"{"days":true,"strength":true,"weights":false,"workouts":true}"#)
    }

    @Test("cheering a workout that is gone counts as done")
    func cheerGone() async throws {
        let transport = StubTransport(status: 404, body: #"{"error":"not_found"}"#)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        try await api.cheer(friend: "ath_2", session: "ses_1")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/friends/ath_2/workouts/ses_1/cheer")
    }
}
