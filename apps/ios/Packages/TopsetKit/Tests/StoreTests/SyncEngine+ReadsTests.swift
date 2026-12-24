import APIClient
import Contracts
import Foundation
import SwiftData
import Testing
import Training
import os

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// A server with one friend: answers Friends' reads, fails the rest, and
/// remembers which paths were read and how many were waiting at once.
private final class FriendlyServer: HTTPTransport {
    struct Seen {
        var paths: [String] = []
        var waiting = 0
        var mostWaiting = 0
    }

    private let seen = OSAllocatedUnfairLock(initialState: Seen())

    private static let alex =
        #"{"athlete_id":"ath_alex","display_name":"Alex","me":false,"friends_since":null,"week":null}"#
    private static let answers = [
        "me": "",
        "friends": #"{"people":[\#(alex)],"latest":[],"strength":[]}"#,
        "ath_alex": #"{"friend":\#(alex),"last_month_days":4,"lifts":[],"workouts":[]}"#,
        "link": #"{"code":"abc","url":"https://mcp.gettopset.app/f/abc"}"#,
        "sharing": #"{"days":true,"workouts":true,"strength":true,"weights":false}"#,
        "challenges": #"{"invites":[],"running":[],"past":[],"trophies":[]}"#,
        "clubs": #"{"clubs":[]}"#,
        "runs": #"{"asks":[],"links":[]}"#,
        "photos": #"{"mine":null,"friends":[{"athlete_id":"ath_alex","version":"0011223344556677"}]}"#,
        "photo": #"{"version":"0011223344556677","jpeg_base64":"/9j/"}"#,
        "month": #"{"month":"2026-11","people":[],"awards":[]}"#,
    ]

    var mostWaiting: Int { seen.withLock { $0.mostWaiting } }

    func reads(of path: String) -> Int { seen.withLock { seen in seen.paths.count { $0 == path } } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        let path = url.lastPathComponent
        seen.withLock { seen in
            seen.paths.append(path)
            seen.waiting += 1
            seen.mostWaiting = max(seen.mostWaiting, seen.waiting)
        }
        try await Task.sleep(for: .milliseconds(50))
        seen.withLock { $0.waiting -= 1 }
        let answer = Self.answers[path]
        // A write is stored with nothing to say.
        let status = answer.map { $0.isEmpty ? 204 : 200 } ?? 500
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        guard let response else { throw APIError.notHTTP }
        return (Data((answer ?? "").utf8), response)
    }
}

@MainActor
@Suite("Sync engine reads")
struct SyncEngineReadsTests {
    let container: ModelContainer
    private let server = FriendlyServer()

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private var api: TopsetAPI { TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: server) }

    /// Alex's page, opened before.
    private func openedPage() throws {
        let json = """
            {"friend":{"athlete_id":"ath_alex","display_name":"Alex","me":false,"friends_since":null,"week":null},
             "last_month_days":1,"lifts":[],"workouts":[]}
            """
        let page = try WireFormat.decoder().decode(FriendPageRecord.self, from: Data(json.utf8))
        container.mainContext.insert(FriendPageState(page, at: .now))
        try container.mainContext.save()
    }

    @Test("a pass reads the server's lists side by side, not one after another")
    func sideBySide() async {
        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        #expect(server.mostWaiting >= 5)
    }

    @Test("the Friends tab is read every pass, and friends' pages only every few minutes")
    func friendPages() async throws {
        try openedPage()
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        #expect(server.reads(of: "ath_alex") == 1)
        let page = try #require(try ModelContext(container).fetch(FetchDescriptor<FriendPageState>()).first)
        #expect(page.page?.lastMonthDays == 4)

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(60))
        #expect(server.reads(of: "friends") == 2)
        #expect(server.reads(of: "challenges") == 2)
        #expect(server.reads(of: "ath_alex") == 1)
        #expect(server.reads(of: "clubs") == 1)

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(301))
        #expect(server.reads(of: "ath_alex") == 2)
    }

    @Test("a pass that brings nothing new writes nothing, so no screen redraws")
    func nothingNew() async throws {
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let first = try friendsRow()
        #expect(first.hasFriends)

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(301))
        #expect(server.reads(of: "clubs") == 2)
        let second = try friendsRow()
        #expect(second.version == first.version)
        #expect(second.updatedAt == first.updatedAt)
    }

    @Test("a change made on the phone that the server doesn't have goes back to the server's copy")
    func serverWins() async throws {
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let context = container.mainContext
        let state = try #require(try context.fetch(FetchDescriptor<FriendsState>()).first)
        state.apply(.empty, at: now)
        try context.save()
        #expect(try !friendsRow().hasFriends)

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(60))
        #expect(try friendsRow().hasFriends)
    }

    /// The Friends row as saved, read fresh.
    private func friendsRow() throws -> FriendsState {
        try #require(try ModelContext(container).fetch(FetchDescriptor<FriendsState>()).first)
    }

    @Test("a friend's photo comes down once, and again only when it changes")
    func friendPhotos() async throws {
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        let photo = try #require(try ModelContext(container).fetch(FetchDescriptor<FriendPhotoState>()).first)
        #expect(photo.id == "ath_alex")
        #expect(photo.jpeg == Data([0xFF, 0xD8, 0xFF]))

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(301))
        #expect(server.reads(of: "photos") == 2)
        #expect(server.reads(of: "photo") == 1)
    }

    @Test("Sync now reads friends' pages again however recently they were read")
    func syncNow() async throws {
        try openedPage()
        let engine = SyncEngine(modelContainer: container)
        let now = Date.now
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now)
        await engine.makeAllDue(now: now)
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: now.addingTimeInterval(1))
        #expect(server.reads(of: "ath_alex") == 2)
    }

    @Test("the friend link waits for the lifter's profile, which setup makes after sign-in")
    func linkWaitsForProfile() async throws {
        let engine = SyncEngine(modelContainer: container)
        _ = await engine.drain(using: api, athleteID: AthleteID())
        #expect(server.reads(of: "friends") == 1)
        #expect(server.reads(of: "link") == 0)

        Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .muscle, experience: .new)
        // A pass from before the profile is due leaves it on the phone, so the server has none to link.
        _ = await engine.drain(using: api, athleteID: AthleteID(), now: .now.addingTimeInterval(-60))
        #expect(server.reads(of: "link") == 0)

        _ = await engine.drain(using: api, athleteID: AthleteID(), now: .now.addingTimeInterval(1))
        #expect(await !engine.waiting(.putProfile))
        #expect(server.reads(of: "link") == 1)
    }
}
