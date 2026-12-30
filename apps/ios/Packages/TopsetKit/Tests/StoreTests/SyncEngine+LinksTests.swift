import APIClient
import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Answers every request with `status`.
private struct StatusTransport: HTTPTransport {
    let status: Int

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        guard
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

extension SyncEngineTests {
    private var outboxCount: Int? { try? container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>()) }

    private func drain(status: Int) async throws -> [LinkUpload] {
        let context = container.mainContext
        let book = LinkBook(context: context)
        let link = FriendLinkRecord(code: "7K3M9Q2X5V", url: "https://mcp.gettopset.app/f/7K3M9Q2X5V")
        book.keep(Data([1]), forFriendLink: link, name: "Connor")
        book.keep(Data([2]), for: LinkBook.url("p", code: "8K3M9Q2X5V"))
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: StatusTransport(status: status))
        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        return try ModelContext(container).fetch(FetchDescriptor<LinkUpload>())
    }

    @Test("a sent picture is let go of; the friend link's keeps the name it was drawn with")
    func linkPictures() async throws {
        let kept = try await drain(status: 204)
        #expect(kept.map(\.name) == ["Connor"])
        #expect(kept.first?.body.isEmpty == true)
        #expect(outboxCount == 0)
    }

    @Test("a link that no longer works doesn't hold up the outbox")
    func deadLink() async throws {
        _ = try await drain(status: 404)
        #expect(outboxCount == 0)
    }

    @Test("a picture that couldn't be sent stays to go later")
    func unsentPictures() async throws {
        let kept = try await drain(status: 503)
        #expect(kept.count == 2)
        #expect(outboxCount == 2)
    }
}
