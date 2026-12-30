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

/// Answers a program link with `status` and everything else as sent, and keeps every request.
private final class LinkTransport: HTTPTransport {
    let status: Int
    let sent = Mutex<[String]>([])

    init(status: Int) { self.status = status }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        let isLink = url.path.contains("/links/")
        sent.withLock { $0.append("\(request.httpMethod ?? "") \(url.lastPathComponent)") }
        let response = HTTPURLResponse(
            url: url, statusCode: isLink ? status : 204, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

extension SyncEngineTests {
    @Test("a friend's program goes up, then joins; a link that died in between is dropped, not sent again")
    func joinsAfterTheProgram() async throws {
        let context = container.mainContext
        let shared = SharedProgramRecord(athleteID: "ath_maya", displayName: "Maya", plan: ProgramBookTests.plan)
        let program = ProgramBook(context: context).startTogether(
            shared.plan, from: shared, code: "7K3M9Q2X5V", startOn: .now)
        let transport = LinkTransport(status: 404)
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)
        let outcome = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        #expect(outcome == .sent(count: 2, remaining: 0))
        let writes = transport.sent.withLock { $0 }.filter { !$0.hasPrefix("GET") }
        #expect(writes == ["PUT \(program.id)", "POST 7K3M9Q2X5V"])
    }
}
