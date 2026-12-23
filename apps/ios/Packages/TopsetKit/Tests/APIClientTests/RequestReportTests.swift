import Contracts
import Foundation
import Synchronization
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("RequestReport")
struct RequestReportTests {
    @Test("every request says how it went, by the contract's name and never the address")
    func reports() async throws {
        let base = try #require(URL(string: "https://api.example.test"))
        let reports = Mutex<[RequestReport]>([])
        let refused = TopsetAPITests.StubTransport(status: 400)
        for transport in [refused, TopsetAPITests.StubTransport(status: 204), TopsetAPITests.Offline()]
            as [any HTTPTransport]
        {
            let api = TopsetAPI(baseURL: base, token: "x", transport: transport) { report in
                reports.withLock { $0.append(report) }
            }
            try? await api.deleteSession(SessionID())
        }
        let got = reports.withLock { $0 }
        #expect(got.map(\.endpoint) == ["deleteSession", "deleteSession", "deleteSession"])
        #expect(got.map(\.status) == [400, 204, nil])
        #expect(got.map(\.succeeded) == [false, true, false])
        #expect(got.last?.networkCode == URLError.notConnectedToInternet.rawValue)
        let sent = refused.sent.withLock { $0.first }
        #expect(sent?.value(forHTTPHeaderField: "X-Topset-Request") == got.first?.reference)
        #expect(Set(got.map(\.reference)).count == 3)
    }
}
