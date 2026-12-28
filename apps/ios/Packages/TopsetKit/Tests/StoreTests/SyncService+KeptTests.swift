import APIClient
import Contracts
import Foundation
import HistoryFiles
import SwiftData
import Synchronization
import Testing
import Training

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// An account that keeps values, files and body metrics as the server does.
private final class AccountServer: HTTPTransport {
    private struct State {
        var items: [String: String?] = [:]
        var files: [String: Data?] = [:]
        var metrics: [[String: Any]] = []
        var writes = 0
    }

    private let state = Mutex(State())

    var writes: Int { state.withLock { $0.writes } }
    var fileKeys: [String] { state.withLock { $0.files.filter { $0.value != nil }.keys.sorted() } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? URL(filePath: "/")
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let key = parts?.queryItems?.first { $0.name == "key" }?.value
        let (status, body) = try answer(url.lastPathComponent, body: request.httpBody, key: key)
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        else { throw APIError.notHTTP }
        return (body, response)
    }

    private func answer(_ path: String, body: Data?, key: String?) throws -> (Int, Data) {
        let decoder = JSONDecoder()
        return try state.withLock { state in
            switch (path, body) {
            case ("kept", let body?):
                for item in try decoder.decode(KeptItemsRecord.self, from: body).items {
                    state.items.updateValue(item.value, forKey: item.key)
                }
                state.writes += 1
                return (204, Data())
            case ("kept", nil):
                let record = KeptRecord(
                    items: state.items.map { KeptItemRecord(key: $0.key, value: $0.value) },
                    files: state.files.map { file in
                        .init(key: file.key, version: file.value.map { KeptText.version(of: $0) })
                    }, asOf: "2026-12-28T00:00:00.000Z")
                return (200, try JSONEncoder().encode(record))
            case ("file", let body?):
                let file = try decoder.decode(KeptFileRecord.self, from: body)
                state.files.updateValue(file.bytes, forKey: file.key)
                return (204, Data())
            case ("file", nil):
                guard let key, let bytes = state.files[key] ?? nil else { return (404, Data("{}".utf8)) }
                return (200, try JSONEncoder().encode(KeptFileRecord(key: key, bytes: bytes)))
            case ("metrics", let body?):
                let batch = try JSONSerialization.jsonObject(with: body) as? [String: Any] ?? [:]
                for var metric in batch["metrics"] as? [[String: Any]] ?? [] {
                    metric["provider"] = batch["provider"]
                    state.metrics.append(metric)
                }
                return (204, Data())
            case ("metrics", nil):
                return (200, try JSONSerialization.data(withJSONObject: ["metrics": state.metrics]))
            default: return (404, Data("{}".utf8))
            }
        }
    }
}

@MainActor
@Suite("Everything stays with the account")
struct SyncServiceKeptTests {
    /// An iPhone with its own database, settings and folders.
    @MainActor
    private struct Phone {
        let sync: SyncService
        let container: ModelContainer
        let defaults: UserDefaults
        let folder: KeptFolder
        let photo: ProfilePhoto
        let api: TopsetAPI

        init(_ server: AccountServer) throws {
            let name = "phone-\(UUID().uuidString)"
            let root = URL.temporaryDirectory.appending(path: name, directoryHint: .isDirectory)
            defaults = try #require(UserDefaults(suiteName: name))
            container = try TopsetStore.makeContainer(inMemory: true)
            folder = KeptFolder(
                photos: ProgressPhotos(folder: root.appending(path: "photos", directoryHint: .isDirectory)),
                routes: RunRouteFiles(folder: root.appending(path: "routes", directoryHint: .isDirectory)))
            photo = ProfilePhoto(
                folder: root.appending(path: "avatar", directoryHint: .isDirectory), defaults: defaults)
            sync = SyncService(container: container, defaults: defaults, folder: folder, photo: photo)
            api = TopsetAPI(baseURL: URL(filePath: "/"), token: "token", transport: server)
        }

        /// One pass with everything the account keeps.
        func pass() async {
            #expect(await sync.exchangeKept(using: api))
            await sync.exchangeFiles(using: { api })
        }

        var routes: [String] { folder.routes.all().map(\.exerciseID) }
    }

    private static let route = RunRoute(lines: [
        [.init(latitude: 40.7664, longitude: -73.9743), .init(latitude: 40.7674, longitude: -73.9743)]
    ])

    @Test("goals, answers, the change log, imports, photos and routes are all there on a new phone")
    func newPhone() async throws {
        let server = AccountServer()
        let old = try Phone(server)
        old.defaults.set(150, forKey: CardioTargetWeek.key)
        old.folder.photos.add(Data("a photo".utf8), takenOn: "2026-12-14")
        old.folder.routes.save(try #require(Self.route), workoutID: "ses_1", exerciseID: "outdoor-run")
        let entry = ChangeEntry(action: .versionCreated, actorName: "You", title: "Version 2", detail: "Added a set")
        entry.revertedAt = Date(timeIntervalSince1970: 1_798_000_000)
        old.container.mainContext.insert(entry)
        let summary = HistoryFile.Summary(workouts: 1, sets: 3, firstDate: "2026-01-02", lastDate: "2026-01-02")
        let batch = ImportBatch(source: .strong, fileName: "strong.csv", summary: summary, at: .now)
        old.container.mainContext.insert(batch)
        let workout = Workout(name: "Push", startedAt: .now)
        workout.importID = batch.id
        old.container.mainContext.insert(workout)
        try old.container.mainContext.save()
        await old.pass()

        let new = try Phone(server)
        let back = Workout(name: "Push", startedAt: .now)
        back.id = workout.id
        new.container.mainContext.insert(back)
        try new.container.mainContext.save()
        await new.pass()
        #expect(new.defaults.integer(forKey: CardioTargetWeek.key) == 150)
        #expect(new.folder.photos.all().map(\.localDate) == ["2026-12-14"])
        #expect(new.routes == ["outdoor-run"])
        let fresh = ModelContext(new.container)
        let changes = try fresh.fetch(FetchDescriptor<ChangeEntry>())
        #expect(changes.map(\.title) == ["Version 2"])
        #expect(changes.first?.revertedAt == entry.revertedAt)
        #expect(try fresh.fetch(FetchDescriptor<ImportBatch>()).map(\.fileName) == ["strong.csv"])
        #expect(try fresh.fetch(FetchDescriptor<Workout>()).map(\.importID) == [batch.id])

        // Settled: neither phone has anything more to say.
        let writes = server.writes
        await new.pass()
        await old.pass()
        #expect(server.writes == writes)
        #expect(await new.sync.unsentFiles() == 0)
    }

    @Test("a photo deleted on one phone goes from the account and the other phone")
    func deleted() async throws {
        let server = AccountServer()
        let (one, two) = (try Phone(server), try Phone(server))
        let photo = try #require(one.folder.photos.add(Data("a photo".utf8), takenOn: "2026-12-14"))
        await one.pass()
        await two.pass()
        #expect(two.folder.photos.all().count == 1)
        one.folder.photos.delete(photo, defaults: one.defaults)
        await one.pass()
        #expect(server.fileKeys.isEmpty)
        two.defaults.removeObject(forKey: KeptValues.readAtKey)
        await two.pass()
        #expect(two.folder.photos.all().isEmpty)
    }

    @Test("signing out and back in brings body weight back, once")
    func bodyWeight() async throws {
        let server = AccountServer()
        let old = try Phone(server)
        BodyLog(context: old.container.mainContext).record(.bodyweightLb, value: 181.2)
        try await old.sync.engine.sendMetrics(using: old.api)
        let new = try Phone(server)
        try await new.sync.engine.restoreMetrics(using: new.api)
        try await new.sync.engine.restoreMetrics(using: new.api)
        let rows = try ModelContext(new.container).fetch(FetchDescriptor<BodyMetric>())
        #expect(rows.map(\.value) == [181.2])
        #expect(rows.allSatisfy { $0.isManual && $0.sentAt != nil && $0.healthSyncedAt != nil })
    }

    @Test("a route goes with its workout")
    func routeDeleted() async throws {
        let server = AccountServer()
        let phone = try Phone(server)
        phone.folder.routes.save(try #require(Self.route), workoutID: "ses_1", exerciseID: "outdoor-run")
        await phone.pass()
        #expect(server.fileKeys == ["route/ses_1/outdoor-run"])
        phone.folder.routes.remove(workoutID: "ses_1", defaults: phone.defaults)
        await phone.pass()
        #expect(server.fileKeys.isEmpty)
    }
}
