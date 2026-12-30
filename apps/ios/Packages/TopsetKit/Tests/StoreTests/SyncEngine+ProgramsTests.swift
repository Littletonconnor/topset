import APIClient
import Contracts
import Foundation
import SwiftData
import Synchronization
import Testing
import Training

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Answers like the API with nothing stored, and keeps every request.
private final class RecordingTransport: HTTPTransport {
    let requests = Mutex<[URLRequest]>([])

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.withLock { $0.append(request) }
        let url = request.url ?? URL(filePath: "/")
        let body: String
        switch (request.httpMethod, url.lastPathComponent) {
        case ("GET", "programs"): body = #"{"programs":[]}"#
        case ("GET", "exercises"): body = #"{"exercises":[]}"#
        case ("GET", _): body = #"{"proposals":[]}"#
        default: body = ""
        }
        let status = request.httpMethod == "PUT" ? 204 : 200
        let response = HTTPURLResponse(
            url: url, statusCode: status, httpVersion: nil, headerFields: [RequestReport.header: "1"])
        guard let response else { throw APIError.notHTTP }
        return (Data(body.utf8), response)
    }

    /// "PUT exercises", "POST accept", in the order sent.
    var sent: [String] {
        requests.withLock { $0 }.filter { $0.httpMethod != "GET" }.map {
            "\($0.httpMethod ?? "") \($0.url?.pathComponents.dropLast().last ?? "")/\($0.url?.lastPathComponent ?? "")"
        }
    }

    func body(endingIn suffix: String) -> [String: Any]? {
        let request = requests.withLock { $0 }.first { $0.url?.path.hasSuffix(suffix) == true }
        return request?.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
}

extension SyncEngineTests {
    @Test("a new lifter's profile goes before the gym and settings saved with it, whichever was queued first")
    func profileFirst() async throws {
        let context = container.mainContext
        let athlete = Profile(context: context).create(
            name: "Sam", account: .none, goal: .strength, experience: .new)
        for entry in try context.fetch(FetchDescriptor<OutboxEntry>()) { context.delete(entry) }
        try context.save()
        let gym = try #require(athlete.gyms.first)
        let preferences = try #require(athlete.preferences)
        Outbox.enqueue(.putGym, recordID: gym.id, in: context)
        Outbox.enqueue(.putSettings, recordID: preferences.id, in: context)
        Outbox.enqueue(.putProfile, recordID: athlete.id, in: context)
        try context.save()

        let transport = RecordingTransport()
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)
        _ = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())
        #expect(transport.sent.count == 3)
        #expect(transport.sent.first == "PUT v1/me")
    }

    @Test("an exercise goes before the decision, and the decision before the program it changed")
    func order() async throws {
        let context = container.mainContext
        let book = ProgramBook(context: context)
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a", changes: [.scaleLoad(slotKey: nil, pct: -10)])
        let record = ProposalRecord(
            id: ProposalID(), createdAt: .now, author: Actor(kind: .ai, connectionId: "con_x", name: "Claude"),
            programID: program.id, title: "Lighter today", reason: "Slept badly.",
            diff: ProposalDiff(fromVersion: nil, toVersion: nil, effectiveFromWeek: nil, items: [], unchanged: nil),
            status: .pending, expiresAt: .distantFuture, payload: .sessionAdjustment(adjustment))
        let draft = Proposal(record)
        context.insert(draft)
        try book.accept(draft)
        let exercise = ExerciseBook(context: context).create(
            ExerciseBook.Draft(
                name: "Belt squat", movement: .squat, muscle: "quads", equipment: .machine, unilateral: false))

        let transport = RecordingTransport()
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: transport)
        let outcome = await SyncEngine(modelContainer: container).drain(using: api, athleteID: AthleteID())

        #expect(outcome == .sent(count: 3, remaining: 0))
        #expect(
            transport.sent == ["PUT exercises/\(exercise.id)", "POST \(draft.id)/accept", "PUT programs/\(program.id)"])
        let accept = try #require(transport.body(endingIn: "/accept"))
        let entry = try #require(
            try context.fetch(FetchDescriptor<ChangeEntry>()).first { $0.action == .adjustmentAccepted })
        #expect(accept["change_id"] as? String == entry.id)
        #expect(accept["override_id"] as? String == entry.overrideID)
    }
}
