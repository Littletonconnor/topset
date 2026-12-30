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

/// A server with one friend that answers the latest as a real one does: each
/// part whole, or left out when its tag was sent. Every write is taken, and
/// every other read fails.
private final class LatestServer: HTTPTransport {
    private static let alex =
        #"{"athlete_id":"ath_alex","display_name":"Alex","me":false,"friends_since":null,"week":null}"#
    private static let parts = [
        "proposals": #"{"proposals":[]}"#,
        "connections": #"{"connections":[]}"#,
        "reports": #"{"reports":[]}"#,
        "goals": #"{"goals":[]}"#,
        "insights": #"{"insights":[],"suppressions":[]}"#,
        "friends": #"{"people":[\#(alex)],"latest":[],"strength":[]}"#,
        "challenges": #"{"invites":[],"running":[],"past":[],"trophies":[]}"#,
    ]

    private let paths = Mutex<[String]>([])
    private let asked = Mutex<[[String: String]]>([])
    /// False for a server from before the route.
    private let hasLatest: Bool

    init(hasLatest: Bool = true) { self.hasLatest = hasLatest }

    func reads(of path: String) -> Int { paths.withLock { $0.count { $0 == path } } }

    /// The tags sent with each ask for the latest, in order.
    var tagsSent: [[String: String]] { asked.withLock { $0 } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        let path = url.lastPathComponent
        paths.withLock { $0.append(path) }
        let (status, body) = answer(path, isWrite: request.httpMethod != "GET", query: url.query() ?? "")
        let response = HTTPURLResponse(
            url: url, statusCode: status, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data(body.utf8), response)
    }

    private func answer(_ path: String, isWrite: Bool, query: String) -> (Int, String) {
        if isWrite { return (204, "") }
        guard path == "latest" else { return Self.parts[path].map { (200, $0) } ?? (500, "") }
        guard hasLatest else { return (404, "") }
        let pairs = query.split(separator: "&").map { $0.split(separator: "=").map(String.init) }
        let tags = Dictionary(pairs.compactMap { $0.count == 2 ? ($0[0], $0[1]) : nil }) { first, _ in first }
        asked.withLock { $0.append(tags) }
        let parts = Self.parts.map { name, value in
            #""\#(name)":{"tag":"tag-\#(name)","value":\#(tags[name] == nil ? value : "null")}"#
        }
        return (200, "{\(parts.joined(separator: ","))}")
    }
}

@MainActor
@Suite("Sync engine, everything in one read")
struct SyncEngineLatestTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func api(_ server: LatestServer) -> TopsetAPI {
        TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server)
    }

    private func friendsRow() throws -> FriendsState {
        try #require(try ModelContext(container).fetch(FetchDescriptor<FriendsState>()).first)
    }

    @Test("a pass asks once for everything, and the friends it brings are kept")
    func oneRequest() async throws {
        let server = LatestServer()
        _ = await SyncEngine(modelContainer: container).drain(using: api(server), athleteID: AthleteID())
        #expect(server.reads(of: "latest") == 1)
        for apart in ["proposals", "connections", "reports", "goals", "insights", "friends", "challenges"] {
            #expect(server.reads(of: apart) == 0, "\(apart) came with the latest")
        }
        #expect(try friendsRow().hasFriends)
    }

    @Test("the next pass sends the tags it holds, and an answer with nothing new changes nothing")
    func nothingNew() async throws {
        let server = LatestServer()
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now)
        let version = try friendsRow().version
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now.addingTimeInterval(60))
        #expect(server.tagsSent.first?.isEmpty == true)
        #expect(server.tagsSent.last?["friends"] == "tag-friends")
        #expect(server.tagsSent.last?.count == 7)
        #expect(try friendsRow().version == version)
        #expect(try friendsRow().hasFriends)
    }

    @Test("everything is asked for whole again after something was sent, and every five minutes")
    func wholeAgain() async throws {
        let server = LatestServer()
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now)
        _ = WorkoutLog(context: container.mainContext).start(at: now.addingTimeInterval(-60))
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now.addingTimeInterval(60))
        #expect(server.tagsSent.last?.isEmpty == true, "the workout sent may have changed any part")
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now.addingTimeInterval(120))
        #expect(server.tagsSent.last?.count == 7)
        _ = await engine.drain(using: api(server), athleteID: AthleteID(), now: now.addingTimeInterval(400))
        #expect(server.tagsSent.last?.isEmpty == true)
    }

    @Test("a server from before the route is asked part by part")
    func olderServer() async throws {
        let server = LatestServer(hasLatest: false)
        _ = await SyncEngine(modelContainer: container).drain(using: api(server), athleteID: AthleteID())
        #expect(server.reads(of: "proposals") == 1)
        #expect(server.reads(of: "friends") == 1)
        #expect(try friendsRow().hasFriends)
    }
}
