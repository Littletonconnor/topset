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

/// One account's workouts as the API keeps them: a save made on an older
/// revision is refused with 412.
final class Account: HTTPTransport {
    private struct Kept {
        var sessions: [String: SessionRecord] = [:]
        var refusals = 0
    }

    private let kept = Mutex(Kept())

    /// What the network does to the next request; it works when there is none.
    enum Trouble { case offline, answerLost }

    private let trouble = Mutex<@Sendable () -> Trouble?>({ nil })

    /// Asks `next` before every request what goes wrong with it.
    func fail(_ next: @escaping @Sendable () -> Trouble?) { trouble.withLock { $0 = next } }

    var refusals: Int { kept.withLock { $0.refusals } }

    func session(_ id: String) -> SessionRecord? { kept.withLock { $0.sessions[id] } }

    /// A save by an app that names no base.
    func store(_ session: SessionRecord) {
        kept.withLock { kept in
            var session = session
            session.meta.rev = (kept.sessions[session.id.rawValue]?.meta.rev ?? -1) + 1
            kept.sessions[session.id.rawValue] = session
        }
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let trouble = trouble.withLock { $0 }()
        if trouble == .offline { throw URLError(.notConnectedToInternet) }
        let url = request.url ?? URL(filePath: "/")
        let (status, body) = try answer(request, id: url.lastPathComponent, base: url.query() ?? "")
        if trouble == .answerLost { throw URLError(.networkConnectionLost) }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        guard let response else { throw APIError.notHTTP }
        return (body, response)
    }

    private func answer(_ request: URLRequest, id: String, base: String) throws -> (Int, Data) {
        if request.httpMethod == "PUT", let body = request.httpBody {
            let sent = try WireFormat.decoder().decode(SessionRecord.self, from: body)
            let rev = session(id)?.meta.rev
            guard base == "base_rev=any" || base == "base_rev=\(rev.map { "\($0)" } ?? "none")" else {
                kept.withLock { $0.refusals += 1 }
                return (412, Data(#"{"error":"stale_base"}"#.utf8))
            }
            store(sent)
            return (200, Data(#"{"rev":\#((rev ?? -1) + 1)}"#.utf8))
        }
        if id == "sessions" {
            let page = SessionPage(sessions: kept.withLock { Array($0.sessions.values) }, earlier: nil)
            return (200, try WireFormat.encoder().encode(page))
        }
        guard let found = session(id) else { return (404, Data()) }
        return (200, try WireFormat.encoder().encode(found))
    }
}

/// One phone of the account, with its own database.
@MainActor
struct Phone {
    let container: ModelContainer
    let engine: SyncEngine
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
        log = WorkoutLog(context: container.mainContext)
    }

    var workout: Workout? {
        (try? container.mainContext.fetch(FetchDescriptor<Workout>()))?.first
    }

    var queued: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>())) ?? -1
    }

    /// The reps of each logged set, lift by lift.
    var reps: [[Int]] {
        workout?.orderedExercises.map { $0.orderedSets.filter(\.isLogged).compactMap(\.reps) }
            .filter { !$0.isEmpty } ?? []
    }

    /// Logs the lift's next planned set, or one more when none is left.
    @discardableResult func logSet(reps: Int, lift: Int = 0, at date: Date) throws -> WorkoutSet {
        let exercise = try #require(workout?.orderedExercises[lift])
        if !exercise.orderedSets.contains(where: { !$0.isLogged }) { log.addSet(to: exercise) }
        let set = try #require(exercise.orderedSets.first { !$0.isLogged })
        log.update(set, loadLb: 185, reps: reps)
        log.log(set, via: .row, restSeconds: 0, at: date)
        return set
    }
}

/// Two phones signed in to one account, both holding the same workout.
@MainActor
@Suite("Sync engine: one workout on two phones")
struct SyncEngineWorkoutsTests {
    private let account = Account()
    private let athlete = AthleteID()
    private let start = Date(timeIntervalSince1970: Date.now.timeIntervalSince1970.rounded(.down) - 1800)
    private let first: Phone
    private let second: Phone

    init() throws {
        first = try Phone()
        second = try Phone()
    }

    private var api: TopsetAPI { TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: account) }

    private func sync(_ phone: Phone, at now: Date = .now) async {
        _ = await phone.engine.drain(using: api, athleteID: athlete, now: now)
    }

    /// The first phone starts bench, logs one set and sends it; the second signs in and picks it up running.
    private func bothRunning() async throws {
        let workout = first.log.start(at: start)
        first.log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        try first.logSet(reps: 8, at: start.addingTimeInterval(60))
        await sync(first)
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: .now))
        _ = try await second.engine.restorePage(through: through, using: api)
        #expect(second.reps == [[8]])
    }

    @Test("a set logged on each phone reaches both, and none is lost")
    func bothSets() async throws {
        try await bothRunning()
        let rows = first.workout?.exercises.first?.sets.count
        try first.logSet(reps: 7, at: start.addingTimeInterval(120))
        try second.logSet(reps: 6, at: start.addingTimeInterval(180))
        await sync(first)
        await sync(second)
        #expect(account.refusals == 1)
        #expect(second.reps == [[8, 7, 6]])
        await sync(first)
        #expect(first.reps == [[8, 7, 6]])
        // The set done on the second phone filled a row planned on the first, not one more.
        #expect(first.workout?.exercises.first?.sets.count == rows)
        #expect(first.queued == 0)
        #expect(second.queued == 0)
        let id = try #require(first.workout?.id)
        let stored = try #require(account.session(id))
        #expect(stored.exercises.flatMap(\.sets).compactMap(\.reps) == [8, 7, 6])
    }

    @Test("finished on one phone, it finishes on the other, with the set that phone had not sent")
    func finished() async throws {
        try await bothRunning()
        try first.logSet(reps: 7, at: start.addingTimeInterval(120))
        _ = second.log.finish(try #require(second.workout), at: start.addingTimeInterval(1200))
        await sync(second)
        await sync(first)
        #expect(first.workout?.status == .completed)
        #expect(first.reps == [[8, 7]])
        #expect(first.workout?.exercises.flatMap(\.sets).count == 2)
        #expect(await first.engine.takePulledLifts() == ["barbell-bench-press"])
        let id = try #require(first.workout?.id)
        let stored = try #require(account.session(id))
        #expect(stored.exercises.flatMap(\.sets).count == 2)
    }

    @Test("a set taken back on one phone is to do again on the other")
    func takenBack() async throws {
        try await bothRunning()
        let set = try #require(second.workout?.exercises.first?.orderedSets.first { $0.isLogged })
        try second.logSet(reps: 6, at: start.addingTimeInterval(120))
        second.log.unlog(set)
        await sync(second)
        await sync(first)
        #expect(first.reps == [[6]])
        #expect(first.queued == 0)
    }

    @Test("a lift added on the other phone arrives after the ones done so far")
    func addedLift() async throws {
        try await bothRunning()
        second.log.add(
            try #require(Catalog.exercise("chest-supported-dumbbell-row")), to: try #require(second.workout), for: nil)
        try second.logSet(reps: 12, lift: 1, at: start.addingTimeInterval(300))
        await sync(second)
        await sync(first)
        #expect(first.reps == [[8], [12]])
        #expect(first.workout?.orderedExercises.map(\.position) == [1, 2])
        // A phone that is alone in changing it is never refused.
        #expect(account.refusals == 0)
    }

    @Test("a workout held since before phones agreed on copies gives the server the set it lacks")
    func heldBefore() async throws {
        try await bothRunning()
        try first.logSet(reps: 7, at: start.addingTimeInterval(120))
        await sync(first)
        // As the older app left it: the second phone's save replaced the first's, and neither kept a copy.
        let id = try #require(first.workout?.id)
        var overwritten = try #require(account.session(id))
        overwritten.exercises[0].sets.removeLast()
        account.store(overwritten)
        await first.engine.forgetAgreed(id)
        let later = Date.now.addingTimeInterval(16 * 60)
        try await first.engine.pullRecent(using: api, now: later)
        #expect(first.reps == [[8, 7]] && first.queued == 1)
        await sync(first, at: later)
        #expect(account.session(id)?.exercises.flatMap(\.sets).count == 2)
    }

    @Test("a new workout expects none stored; one from long ago replaces what is, as it always did")
    func firstSave() async throws {
        try await bothRunning()
        let id = try #require(first.workout?.id)
        await first.engine.forgetAgreed(id)
        try first.logSet(reps: 7, at: start.addingTimeInterval(120))
        await sync(first)
        #expect(account.refusals == 1)
        #expect(first.reps == [[8, 7]])

        let old = try Phone()
        let past = old.log.start(at: start.addingTimeInterval(-60 * 86_400))
        old.log.add(try #require(Catalog.exercise("barbell-bench-press")), to: past, for: nil)
        try old.logSet(reps: 5, at: past.startedAt)
        await sync(old)
        let kept = try #require(old.workout?.id)
        await old.engine.forgetAgreed(kept)
        old.log.saveNote("Belt from now on", on: past)
        await sync(old)
        #expect(account.refusals == 1)
        #expect(account.session(kept)?.note == "Belt from now on")
    }
}
