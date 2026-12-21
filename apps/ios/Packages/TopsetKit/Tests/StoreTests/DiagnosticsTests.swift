import APIClient
import Foundation
import Synchronization
import Testing

@testable import Store

// Serialized: two tests install the one process-wide sink.
@Suite("Diagnostics", .serialized)
struct DiagnosticsTests {
    @Test("no network, cancellation and an expired sign-in are normal use, not issues")
    func expected() {
        let normal: [any Error] = [
            URLError(.notConnectedToInternet), CancellationError(), APIError.unauthorized,
            APIError.unavailable(status: nil), AuthError.offline, AuthError.signedOut, AuthError.wrongCode,
        ]
        for error in normal {
            #expect(Diagnostics.issue(for: error, area: "sync") == nil)
        }
    }

    @Test("Health access turned down or not yet asked for is the lifter's choice, not an issue")
    func healthPermission() {
        for code in [4, 5] {
            let error = NSError(domain: Diagnostics.healthKitDomain, code: code)
            #expect(Diagnostics.issue(for: error, area: "health.run_delivery") == nil)
        }
        let locked = NSError(domain: Diagnostics.healthKitDomain, code: 6)
        #expect(Diagnostics.issue(for: locked, area: "health.run_delivery")?.code == 6)
    }

    @Test("a refused change keeps its status and drops the server's message")
    func rejected() {
        let error = APIError.rejected(status: 422, message: "bench 225")
        let issue = Diagnostics.issue(for: error, area: "sync.putSession")
        #expect(issue == Diagnostics.Issue(area: "sync.putSession", kind: "APIError.rejected", code: 422))
    }

    @Test("a server error is an issue; no status means no network")
    func unavailable() {
        #expect(Diagnostics.issue(for: APIError.unavailable(status: 503), area: "a")?.code == 503)
        #expect(Diagnostics.issue(for: APIError.unavailable(status: nil), area: "a") == nil)
    }

    @Test("a decoding error names the path of keys, not the value")
    func decoding() throws {
        struct Plan: Decodable { let days: [Day] }
        struct Day: Decodable { let name: String }
        let data = Data(#"{"days":[{"name":"Push"},{"title":"Pull"}]}"#.utf8)
        let error = try #require(throws: DecodingError.self) { try JSONDecoder().decode(Plan.self, from: data) }
        let issue = try #require(Diagnostics.issue(for: error, area: "program-version.decode"))
        #expect(issue.kind == "DecodingError")
        #expect(issue.detail == "days.[1].name")
    }

    @Test("any other error is its domain and code, without its message")
    func other() {
        let error = NSError(domain: NSCocoaErrorDomain, code: 134_030, userInfo: [NSLocalizedDescriptionKey: "secret"])
        #expect(
            Diagnostics.issue(for: error, area: "workout-log.save")
                == Diagnostics.Issue(area: "workout-log.save", kind: NSCocoaErrorDomain, code: 134_030))
    }

    @Test("each issue reaches the sink once per launch, and notes pass through")
    func sink() {
        let received = Received()
        Diagnostics.install(
            Diagnostics.Sink(
                issue: { issue in received.issues.withLock { $0.append(issue) } },
                note: { note in received.notes.withLock { $0.append(note) } }))
        defer { Diagnostics.install(nil) }

        let area = "diagnostics-test"
        Diagnostics.report(APIError.rejected(status: 400, message: nil), area: area)
        Diagnostics.report(APIError.rejected(status: 400, message: nil), area: area)
        Diagnostics.report(URLError(.timedOut), area: area)
        Diagnostics.note("test finished", area: "diagnostics-test", ["sent": 3, "late": false])

        #expect(received.issues.withLock { $0.filter { $0.area == area } }.count == 1)
        let note = Diagnostics.Note(
            area: "diagnostics-test", message: "test finished", attributes: ["sent": .int(3), "late": .bool(false)])
        #expect(received.notes.withLock { $0.contains(note) })
    }

    @Test("a note costs well under a millisecond, so the 50 ms log-a-set path can afford one")
    func noteCost() {
        let received = Received()
        Diagnostics.install(
            Diagnostics.Sink(issue: { _ in }, note: { note in received.notes.withLock { $0.append(note) } }))
        defer { Diagnostics.install(nil) }

        let count = 1_000
        let elapsed = ContinuousClock().measure {
            for _ in 0..<count {
                Diagnostics.note("set logged", area: "workout", ["via": .name("row"), "rest_seconds": 120])
            }
        }
        #expect(received.notes.withLock { $0.count } == count)
        #expect(elapsed / count < .microseconds(100), "a note took \(elapsed / count)")
    }
}

/// What the test sink was given.
private final class Received: Sendable {
    let issues = Mutex<[Diagnostics.Issue]>([])
    let notes = Mutex<[Diagnostics.Note]>([])
}
