import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The one request an open app makes each minute.
extension TopsetAPITests {
    @Test("the latest is asked for with the stamps held, and a part that still stands comes back without a value")
    func latest() async throws {
        let unchanged = ["proposals", "reports", "goals", "insights", "friends", "challenges"]
            .map { #""\#($0)":{"tag":"new-\#($0)","value":null}"# }
        let body =
            "{\(unchanged.joined(separator: ",")),\"connections\":{\"tag\":\"c2\",\"value\":{\"connections\":[]}}}"
        let transport = StubTransport(status: 200, body: body)
        let api = TopsetAPI(baseURL: try #require(Self.base), token: "x", transport: transport)
        let latest = try await api.latest(
            held: ["proposals": "p1", "connections": "c1"], reportsSince: Date(timeIntervalSince1970: 0))
        #expect(latest.proposals.value == nil)
        #expect(latest.connections.value?.connections.isEmpty == true)
        #expect(latest.changed == 1)
        #expect(latest.stamps["connections"] == "c2" && latest.stamps["friends"] == "new-friends")
        let request = try #require(transport.sent.withLock { $0.first })
        #expect(request.url?.path() == "/v1/latest")
        let asked = request.url?.query() ?? ""
        #expect(asked.contains("connections=c1&proposals=p1"))
        #expect(asked.contains("reports_since=1970-01-01T00:00:00Z"))
    }
}
