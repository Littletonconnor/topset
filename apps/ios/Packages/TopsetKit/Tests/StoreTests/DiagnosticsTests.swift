import APIClient
import Contracts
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
        let refused = NSError(domain: Diagnostics.healthKitDomain, code: 4)
        let notAsked = NSError(domain: Diagnostics.healthKitDomain, code: 5)
        #expect(Diagnostics.issue(for: refused, area: "health.runs") == nil)
        #expect(Diagnostics.issue(for: notAsked, area: "health.runs") == nil)
        // Background delivery refused means the build was signed without it.
        #expect(Diagnostics.issue(for: refused, area: "health.run_delivery")?.code == 4)
    }

    @Test("a read turned away because the phone is locked waits; a write turned away is an issue")
    func healthLocked() {
        let locked = NSError(domain: Diagnostics.healthKitDomain, code: 6)
        for area in ["health.body", "health.runs", "health.late-heart"] {
            #expect(Diagnostics.issue(for: locked, area: area) == nil)
            #expect(Diagnostics.expectedNote(for: locked, area: area)?.attributes["code"] == .int(6))
        }
        #expect(Diagnostics.issue(for: locked, area: "health.export-workout")?.code == 6)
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

    @Test("signing in marks reports with the account id, and signing out takes it off")
    func identify() {
        let accounts = Mutex<[String?]>([])
        Diagnostics.install(
            Diagnostics.Sink(issue: { _ in }, note: { _ in }, account: { id in accounts.withLock { $0.append(id) } }))
        defer { Diagnostics.install(nil) }

        let id = AthleteID()
        Diagnostics.identify(id)
        Diagnostics.identify(nil)

        #expect(accounts.withLock { $0 } == [id.rawValue, nil])
    }

    @Test("no network leaves a note once per launch, and work stopped on purpose leaves nothing")
    func expectedNote() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for _ in 0..<2 { Diagnostics.report(URLError(.timedOut), area: "expected-test") }
        Diagnostics.report(CancellationError(), area: "expected-test")

        let notes = received.notes.withLock { $0.filter { $0.area == "expected-test" } }
        #expect(notes.map(\.message) == ["expected failure"])
        #expect(notes.first?.attributes["code"] == .int(URLError.timedOut.rawValue))
    }

    @Test("attempt gives the value, or nil and an issue under the calling file's area")
    func attempt() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        let numbers = Data("[1,2]".utf8)
        #expect(Diagnostics.attempt { try JSONDecoder().decode([Int].self, from: numbers) } == [1, 2])
        #expect(Diagnostics.attempt { try JSONDecoder().decode([String].self, from: numbers) } == nil)

        // Other suites sync at the same time, and their unreadable answers land here too.
        let issues = received.issues.withLock { $0.filter { $0.area == "diagnostics-tests" } }
        #expect(issues.map(\.kind) == ["DecodingError"])
    }

    @Test("a file's area is its component, then what the extension does")
    func areas() {
        #expect(Diagnostics.area(ofFile: "Store/ProgramBook+Ramp.swift") == "program-book.ramp")
        #expect(Diagnostics.area(ofFile: "Store/Outbox.swift") == "outbox")
    }

    @Test("what ran past its budget is a warning once per launch; every run is timed")
    func timing() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for ms in [20.0, 80, 90] {
            Diagnostics.timing("test timed", area: "timing-test", Wait(ms: ms, budget: 50))
        }

        let issues = received.issues.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(issues == [.init(area: "timing-test", kind: "Slow: test timed", code: nil, isWarning: true)])
        let notes = received.notes.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(notes.map { $0.attributes["ms"] } == [.double(20), .double(80), .double(90)])
    }

    @Test("a failed request joins the trail with its reference; an answered one is only logged")
    func requests() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for status in [204, 503] {
            Diagnostics.request(
                RequestReport(
                    reference: "ref-\(status)", method: "PUT", endpoint: "putSession", status: status,
                    networkCode: nil, ms: 12, succeeded: status == 204))
        }

        let notes = received.notes.withLock { $0.filter { $0.area == "network" } }
        #expect(notes.map(\.isStep) == [false, true])
        #expect(notes.last?.attributes["request_ref"] == .name("ref-503"))
    }

    @Test("a note costs well under a millisecond, so the 50 ms log-a-set path can afford one")
    func noteCost() throws {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        let runs = (0..<5).map { _ in
            ContinuousClock().measure {
                for _ in 0..<1_000 {
                    Diagnostics.note("set logged", area: "workout", ["via": .name("row"), "rest_seconds": 120])
                }
            }
        }
        #expect(received.notes.withLock { $0.count } == 5_000)
        let fastest = try #require(runs.min()) / 1_000
        #expect(fastest < .microseconds(100), "a note took \(fastest)")
    }
}

/// What the test sink was given.
private final class Received: Sendable {
    let issues = Mutex<[Diagnostics.Issue]>([])
    let notes = Mutex<[Diagnostics.Note]>([])

    /// One the app's failures and notes now go to.
    static func installed() -> Received {
        let received = Received()
        Diagnostics.install(
            Diagnostics.Sink(
                issue: { issue in received.issues.withLock { $0.append(issue) } },
                note: { note in received.notes.withLock { $0.append(note) } }))
        return received
    }
}
