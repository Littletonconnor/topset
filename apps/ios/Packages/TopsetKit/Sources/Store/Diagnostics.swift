import APIClient
import Contracts
import Foundation
import Synchronization

/// What the app tells crash reporting while it runs.
///
/// Issues are failures the app survives but that should never happen: a
/// save that did not stick, a change the server refused, a record that would
/// not decode. Each is logged where it happens, and also handed to the sink
/// the app installs at launch, which sends it to crash reporting.
///
/// Notes are what the app did: a workout opened, a sync run finished, a tab
/// shown. They become logs, and the trail of steps a crash or issue arrives
/// with. A note's message is a fixed past-tense phrase ("workout finished"),
/// its area is a lowercase component ("sync"), and its values go in
/// snake_case attributes with units in the key ("rest_seconds"), so logs can
/// be searched and counted by any of them. Nothing in a note names the
/// lifter's training or gives its figures (no loads, reps, RPE, best values
/// or exercise names): counts, durations and code-defined names only.
///
/// An issue names where it happened and what kind of error it was, never
/// what the error said: messages can carry the lifter's data. Failures that
/// are part of normal use, such as no network or an expired sign-in, are
/// not issues: each is noted instead, so the trail still says it happened.
/// Issues and expected failures are sent once per launch, so a retry loop or
/// a list that redraws cannot repeat them.
public enum Diagnostics {
    public struct Issue: Sendable, Hashable {
        /// Where it happened, such as "sync.putSession" or "workout-log.save".
        public let area: String
        /// The error's type and case, such as "APIError.rejected" or "NSCocoaErrorDomain".
        public let kind: String
        /// An HTTP status for API errors, else the error's code.
        public let code: Int?
        /// For a decoding error, the path of keys to the value that failed; for a slow wait, its longest step.
        public let detail: String?
        /// How long something slow took, in milliseconds.
        public let ms: Double?
        /// True for something to work through, such as a slow save, rather than a failure.
        public let isWarning: Bool

        public init(
            area: String, kind: String, code: Int?, detail: String? = nil, ms: Double? = nil, isWarning: Bool = false
        ) {
            self.area = area
            self.kind = kind
            self.code = code
            self.detail = detail
            self.ms = ms
            self.isWarning = isWarning
        }
    }

    /// An attribute's value: a count, a duration, a flag or a name from a
    /// fixed set, never text the lifter typed or a record's id.
    public enum Value: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral,
        ExpressibleByBooleanLiteral
    {
        case int(Int)
        case double(Double)
        case bool(Bool)
        case name(String)

        public init(integerLiteral value: Int) { self = .int(value) }
        public init(floatLiteral value: Double) { self = .double(value) }
        public init(booleanLiteral value: Bool) { self = .bool(value) }
    }

    /// One thing the app did.
    public struct Note: Sendable, Hashable {
        /// The component that did it, such as "sync" or "workout".
        public let area: String
        /// A fixed phrase, such as "sync finished". Values go in `attributes`.
        public let message: String
        /// snake_case keys, such as `["sent": 3, "remaining": 0]`.
        public let attributes: [String: Value]
        /// Whether it joins the trail of steps an issue arrives with. False for
        /// what happens by itself all the time, which would push the steps out.
        public let isStep: Bool

        public init(area: String, message: String, attributes: [String: Value] = [:], isStep: Bool = true) {
            self.area = area
            self.message = message
            self.attributes = attributes
            self.isStep = isStep
        }
    }

    /// Where issues and notes go.
    public struct Sink: Sendable {
        public var issue: @Sendable (Issue) -> Void
        public var note: @Sendable (Note) -> Void
        /// Told whose reports the next ones are: the account id, or nil without an account.
        public var account: (@Sendable (String?) -> Void)?
        /// Ends the app on purpose, so a tester can see a crash arrive in the report.
        public var crash: (@Sendable () -> Void)?
        /// Takes a slow moment in place of `issue`, with when it was, to add what ran meanwhile.
        public var slow: (@Sendable (Issue, ClosedRange<ContinuousClock.Instant>) -> Void)?

        public init(
            issue: @escaping @Sendable (Issue) -> Void, note: @escaping @Sendable (Note) -> Void,
            account: (@Sendable (String?) -> Void)? = nil, crash: (@Sendable () -> Void)? = nil,
            slow: (@Sendable (Issue, ClosedRange<ContinuousClock.Instant>) -> Void)? = nil
        ) {
            self.issue = issue
            self.note = note
            self.account = account
            self.crash = crash
            self.slow = slow
        }
    }

    /// Where the build came from, once the App Store has said: "testflight",
    /// "production" or "development". Nil until the first launch has asked.
    public static var distribution: String? {
        UserDefaults.standard.string(forKey: distributionKey)
    }

    /// The key the launch writes `distribution` under.
    public static let distributionKey = "app.topset.distribution"

    /// True in a TestFlight build that reports crashes: the one place a test crash is offered.
    public static var canCrashForTest: Bool {
        distribution == "testflight" && state.withLock { $0.sink?.crash } != nil
    }

    /// Ends the app through the crash reporter, when it offers that.
    public static func crashForTest() {
        state.withLock { $0.sink?.crash }?()
    }

    private struct State {
        var sink: Sink?
        var sent: Set<Issue> = []
        var expected: Set<Note> = []
        /// When something last ran past its budget, already raised or not.
        var lastSlow: ContinuousClock.Instant?
        var lastStep: Step?
    }

    /// The last step in the trail, by its fixed phrase.
    struct Step {
        let message: String
        let at: ContinuousClock.Instant
    }

    static var lastStep: Step? { state.withLock { $0.lastStep } }

    private static let state = Mutex(State())

    /// Sends every later issue and note to `sink`; nil stops reporting.
    public static func install(_ sink: Sink?) {
        state.withLock { $0 = State(sink: sink) }
    }

    /// Marks what is sent from here on with the lifter's account id, so one
    /// search finds everything that failed for them. The id is the only thing
    /// about them that is sent; nil, without an account, sends none.
    static func identify(_ account: AthleteID?) {
        state.withLock { $0.sink }?.account?(account?.rawValue)
    }

    /// Hands `error` to the sink unless it was already sent: as an issue, or
    /// as a note when it is part of normal use.
    public static func report(_ error: any Error, area: String) {
        if let issue = issue(for: error, area: area) {
            raise(issue)
        } else if let note = expectedNote(for: error, area: area) {
            let sink = state.withLock { state in state.expected.insert(note).inserted ? state.sink : nil }
            sink?.note(note)
        }
    }

    /// Hands an issue to the sink, unless it was already sent.
    /// - Parameters:
    ///   - detail: what this one adds, which doesn't make it another issue.
    ///   - ms: how long this one took, which doesn't either.
    static func raise(
        _ issue: Issue, detail: String? = nil, ms: Double? = nil,
        during moment: ClosedRange<ContinuousClock.Instant>? = nil
    ) {
        let sink = state.withLock { state in state.sent.insert(issue).inserted ? state.sink : nil }
        let full = Issue(
            area: issue.area, kind: issue.kind, code: issue.code, detail: detail ?? issue.detail, ms: ms ?? issue.ms,
            isWarning: issue.isWarning)
        if let moment, let slow = sink?.slow { slow(full, moment) } else { sink?.issue(full) }
    }

    /// Records that something happened. `message` and `area` are string
    /// literals, so neither can carry the lifter's data; counts and names go
    /// in `attributes`.
    /// - Parameter isStep: false for a measurement, which would push the lifter's own steps out of the trail.
    public static func note(
        _ message: StaticString, area: StaticString, _ attributes: [String: Value] = [:], isStep: Bool = true
    ) {
        send(Note(area: "\(area)", message: "\(message)", attributes: attributes, isStep: isStep))
    }

    /// Remembers that something slow was just reported.
    static func markSlow() {
        state.withLock { $0.lastSlow = .now }
    }

    /// Whether something slow has been reported since `moment`.
    static func wasSlow(since moment: ContinuousClock.Instant) -> Bool {
        state.withLock { $0.lastSlow.map { $0 >= moment } ?? false }
    }

    static func send(_ note: Note) {
        let sink = state.withLock { state in
            if note.isStep { state.lastStep = Step(message: note.message, at: .now) }
            return state.sink
        }
        sink?.note(note)
    }

}

extension Diagnostics {
    /// The note an expected failure leaves, or nil for work stopped on purpose.
    static func expectedNote(for error: any Error, area: String) -> Note? {
        if error is CancellationError { return nil }
        let error = error as NSError
        return Note(
            area: area, message: "expected failure",
            attributes: ["kind": .name(error.domain), "code": .int(error.code)])
    }

    /// The issue `error` becomes, or nil when it is expected.
    public static func issue(for error: any Error, area: String) -> Issue? {
        switch error {
        case is CancellationError, is URLError:
            return nil
        case let error as APIError:
            switch error {
            case .unauthorized, .unavailable(status: nil): return nil
            case .unavailable(let status?): return Issue(area: area, kind: "APIError.unavailable", code: status)
            case .rejected(let status, _): return Issue(area: area, kind: "APIError.rejected", code: status)
            case .notHTTP: return Issue(area: area, kind: "APIError.notHTTP", code: nil)
            }
        case let error as AuthError:
            return error == .failed ? Issue(area: area, kind: "AuthError.failed", code: nil) : nil
        case let error as DecodingError:
            return Issue(area: area, kind: "DecodingError", code: nil, detail: path(of: error))
        default:
            let error = error as NSError
            if isPermissionState(error, area: area) || isLockedRead(error, area: area) { return nil }
            return Issue(area: area, kind: error.domain, code: error.code)
        }
    }

    /// Health's own error domain, named here so Store need not import HealthKit.
    static let healthKitDomain = "com.apple.healthkit"

    /// Health access the lifter turned down (4) or has not been asked for yet
    /// (5): the lifter's choice, which Settings > Health offers again, not a failure.
    /// No lifter can turn down background delivery: there, 4 means the build
    /// was signed without its entitlement.
    private static func isPermissionState(_ error: NSError, area: String) -> Bool {
        guard error.domain == healthKitDomain else { return false }
        return error.code == 5 || (error.code == 4 && area != "health.run_delivery")
    }

    /// Health is locked while the phone is (6), so a read in the background
    /// waits: the next refresh reads the same days again and nothing is lost.
    /// A write is not read again, so one the lock turned away stays an issue.
    private static func isLockedRead(_ error: NSError, area: String) -> Bool {
        error.domain == healthKitDomain && error.code == 6 && !area.hasPrefix("health.export")
    }

    /// The coding keys to the value that failed, which name fields, never their contents.
    private static func path(of error: DecodingError) -> String? {
        let context: DecodingError.Context? =
            switch error {
            case .typeMismatch(_, let context), .valueNotFound(_, let context), .keyNotFound(_, let context),
                .dataCorrupted(let context):
                context
            @unknown default: nil
            }
        guard let context else { return nil }
        var keys = context.codingPath.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }
        if case .keyNotFound(let key, _) = error { keys.append(key.stringValue) }
        return keys.isEmpty ? nil : keys.joined(separator: ".")
    }
}
