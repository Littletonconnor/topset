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

    @Test("a workout's sender is read, then asked, by the link's code")
    func sender() async throws {
        let reads = StubTransport(status: 200, body: #"{"first_name":"Sam","standing":"stranger"}"#)
        let sender = try await TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: reads)
            .workoutSender(code: "X24DFTPTWY")
        #expect(sender == WorkoutSenderRecord(firstName: "Sam", standing: .stranger))
        let asks = StubTransport(status: 204)
        try await TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: asks)
            .askWorkoutSender(code: "X24DFTPTWY")
        let request = try #require(asks.sent.withLock { $0.first })
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/v1/friends/senders/X24DFTPTWY")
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
}
