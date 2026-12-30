import APIClient
import Foundation
import SwiftData
import Synchronization
import Testing

@testable import Contracts
@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Takes every write and remembers it, and answers every read with nothing.
private final class WriteServer: HTTPTransport {
    private let writes = Mutex<[String]>([])
    var sent: [String] { writes.withLock { $0 } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        if let method = request.httpMethod, method != "GET" { writes.withLock { $0.append("\(method) \(url.path())") } }
        let isRead = request.httpMethod == "GET"
        let response = HTTPURLResponse(
            url: url, statusCode: isRead ? 500 : 204, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

@MainActor
@Suite("Blocking and taking it back")
struct FriendsBookBlocksTests {
    let container: ModelContainer
    let book: FriendsBook
    let now = Date(timeIntervalSince1970: 1_798_480_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
    }

    private func person(_ id: String, me: Bool = false) -> FriendRecord {
        FriendRecord(athleteID: id, displayName: id, me: me, friendsSince: nil, week: nil)
    }

    private func challenge(_ id: String, with others: [String]) throws -> ChallengeRecord {
        let members = (["ath_me"] + others).map {
            #"{"athlete_id":"\#($0)","display_name":"\#($0)","me":\#($0 == "ath_me"),"state":"joined"}"#
        }
        let json = """
            {"id":"\(id)","kind":"week","exercise_id":null,"starts_on":"2026-12-21","ends_on":"2026-12-27",
             "state":"running","invited_by":"ath_me","can_pause":false,"several":true,
             "members":[\(members.joined(separator: ","))]}
            """
        return try WireFormat.decoder().decode(ChallengeRecord.self, from: Data(json.utf8))
    }

    /// The lifter with Riley and Kim, in a challenge with both and one with Kim alone.
    private func seed() throws -> FriendsState {
        let state = FriendsState(at: now)
        container.mainContext.insert(state)
        state.apply(
            FriendsTabRecord(
                people: [person("ath_me", me: true), person("ath_riley"), person("ath_kim")], latest: [], strength: []),
            at: now)
        state.apply(
            ChallengesRecord(
                invites: [],
                running: [
                    try challenge("chl_both", with: ["ath_riley", "ath_kim"]),
                    try challenge("chl_kim", with: ["ath_kim"]),
                ], past: [], trophies: []))
        try container.mainContext.save()
        return state
    }

    private var outbox: [String] {
        let entries = (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
        return entries.map(\.key).sorted()
    }

    @Test("a block takes the lifter out of every challenge they share, and lists who was blocked")
    func blocks() throws {
        let state = try seed()
        book.block("ath_riley", at: now)
        #expect(state.tab.people.map(\.athleteID) == ["ath_me", "ath_kim"])
        #expect(state.challenges.running.map(\.id) == ["chl_kim"])
        #expect(state.tab.blocked == [BlockedLifterRecord(athleteID: "ath_riley", displayName: "ath_riley")])
        #expect(outbox == ["block_friend:ath_riley"])
    }

    @Test("unblocking goes up after the block, and doesn't bring the friend back")
    func unblocks() async throws {
        let state = try seed()
        book.block("ath_riley", at: now)
        book.unblock("ath_riley", at: now.addingTimeInterval(1))
        #expect(state.tab.blocked == [])
        #expect(state.tab.people.map(\.athleteID) == ["ath_me", "ath_kim"])
        let server = WriteServer()
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server)
        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        #expect(server.sent == ["POST /v1/friends/ath_riley/block", "DELETE /v1/friends/ath_riley/block"])
    }

    @Test("blocking again takes the last word")
    func blocksAgain() throws {
        _ = try seed()
        book.unblock("ath_riley", at: now)
        book.block("ath_riley", at: now.addingTimeInterval(1))
        #expect(outbox == ["block_friend:ath_riley"])
    }

    @Test("the server's list keeps what this phone changed and hasn't sent")
    func waits() async throws {
        _ = try seed()
        book.unblock("ath_dana", at: now)
        book.block("ath_riley", at: now)
        let names = { (id: String) in BlockedLifterRecord(athleteID: id, displayName: id) }
        let engine = SyncEngine(modelContainer: container)
        let blocked = await engine.blocked([names("ath_dana"), names("ath_lee")], kept: [names("ath_riley")])
        #expect(blocked?.map(\.id) == ["ath_riley", "ath_lee"])
        #expect(await engine.blocked(nil, kept: nil) == nil, "a server from before the list")
    }
}
