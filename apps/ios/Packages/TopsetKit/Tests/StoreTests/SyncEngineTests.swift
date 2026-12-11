import APIClient
import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Answers every request with 204, after running `during` as if the lifter
/// kept tapping while the request was out.
private struct SlowTransport: HTTPTransport {
    let during: @Sendable () async -> Void

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        await during()
        let url = request.url ?? URL(filePath: "/")
        let response = HTTPURLResponse(url: url, statusCode: 204, httpVersion: nil, headerFields: nil)
        guard let response else { throw APIError.notHTTP }
        return (Data(), response)
    }
}

@MainActor
@Suite("Sync engine")
struct SyncEngineTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func api(during: @escaping @Sendable () async -> Void = {}) -> TopsetAPI {
        TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: SlowTransport(during: during))
    }

    private var entries: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>())) ?? -1
    }

    @Test("an accepted change leaves the outbox")
    func sends() async throws {
        _ = log.start(at: .now.addingTimeInterval(-60))
        let engine = SyncEngine(modelContainer: container)
        let outcome = await engine.drain(using: api(), athleteID: AthleteID())
        #expect(outcome == .sent(count: 1, remaining: 0))
        #expect(entries == 0)
    }

    @Test("a change made while the request is out is kept and sent next")
    func editDuringSend() async throws {
        let workout = log.start(at: .now.addingTimeInterval(-60))
        let id = workout.id
        let container = container
        let engine = SyncEngine(modelContainer: container)
        let outcome = await engine.drain(
            using: api {
                await MainActor.run {
                    let log = WorkoutLog(context: container.mainContext)
                    if let running = log.activeWorkout(), running.id == id {
                        log.saveNote("Left shoulder", on: running)
                    }
                }
            },
            athleteID: AthleteID()
        )
        #expect(outcome == .sent(count: 1, remaining: 1))
        #expect(entries == 1)
    }
}
