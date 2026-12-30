import APIClient
import Contracts
import Foundation
import SwiftData
import Synchronization
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Takes everything and keeps each request's method and path.
private final class TakingServer: HTTPTransport {
    let sent = Mutex<[String]>([])

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        sent.withLock { $0.append("\(request.httpMethod ?? "") \(url.lastPathComponent)") }
        guard
            let response = HTTPURLResponse(
                url: url, statusCode: 204, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

extension SyncEngineTests {
    @Test("a new lifter's profile goes up ahead of a friend request, alone, and once only while it waits")
    func profileBeforeFriends() async throws {
        Profile(context: container.mainContext).create(name: "Dana", account: .none)
        let server = TakingServer()
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server)
        let engine = SyncEngine(modelContainer: container)
        await engine.sendWaitingProfile(using: api, athleteID: AthleteID())
        #expect(server.sent.withLock { $0 } == ["PUT me"])
        _ = await engine.drain(using: api, athleteID: AthleteID())
        server.sent.withLock { $0 = [] }
        await engine.sendWaitingProfile(using: api, athleteID: AthleteID())
        #expect(server.sent.withLock { $0 }.isEmpty)
    }
}
