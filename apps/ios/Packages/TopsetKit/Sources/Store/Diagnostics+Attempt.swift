import APIClient
import Foundation

extension Diagnostics {
    /// `try?` that keeps the failure: nil when `work` throws, and the error
    /// goes to crash reporting under the calling file. For reads and writes
    /// that never fail on a healthy phone, where a plain `try?` would show the
    /// lifter an empty screen and tell nobody.
    ///
    ///     let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
    @discardableResult
    public static func attempt<Answer>(
        _ work: () throws -> Answer, file: StaticString = #fileID
    ) -> Answer? {
        do {
            return try work()
        } catch {
            Diagnostics.report(error, area: area(ofFile: "\(file)"))
            return nil
        }
    }

    /// The area a file reports under: "Store/ProgramBook+Ramp.swift" is "program-book.ramp".
    static func area(ofFile file: String) -> String {
        let name = file.split(separator: "/").last.map(String.init) ?? file
        let stem = name.hasSuffix(".swift") ? String(name.dropLast(6)) : name
        return stem.split(separator: "+").map(hyphenated).joined(separator: ".")
    }

    /// "ProgramBook" as "program-book".
    private static func hyphenated(_ name: Substring) -> String {
        var words = ""
        var previous: Character?
        for letter in name {
            if letter.isUppercase, previous?.isLowercase == true { words.append("-") }
            words.append(letter)
            previous = letter
        }
        return words.lowercased()
    }

    /// Notes something the lifter waited for and how long it took, and raises
    /// it once per launch when it ran past its budget, so a slow
    /// phone shows up without anyone saying so. A wait timed in steps says which took longest.
    public static func timing(
        _ message: StaticString, area: StaticString, _ wait: Wait, _ attributes: [String: Value] = [:]
    ) {
        var measured = attributes
        measured["ms"] = .double(wait.ms)
        for (name, ms) in wait.steps { measured["\(name)_ms"] = .double(ms) }
        note(message, area: area, measured)
        guard wait.ms > wait.budget else { return }
        let slow = Issue(area: "\(area)", kind: "Slow: \(message)", code: nil, isWarning: true)
        let longest = wait.steps.max { $0.value < $1.value }.map { "\($0.key)" }
        raise(slow, detail: longest)
    }

    /// Records are in what the server sent that this build can't read. They
    /// are left out, so the lifter misses them without knowing.
    static func reportUnreadable(_ count: Int, area: String) {
        guard count > 0 else { return }
        raise(Issue(area: area, kind: "UnreadableRecords", code: nil))
    }

    /// One answered or failed request, from the API client. Answers are logged
    /// alone, because the trail of steps would hold little else; a failure
    /// joins the trail, so the issue that follows arrives with its reference.
    static func request(_ report: RequestReport) {
        var attributes: [String: Value] = [
            "method": .name(report.method), "endpoint": .name(report.endpoint), "ms": .double(report.ms),
            // Random and made for this one request: it finds the server's own line, and nobody.
            "request_ref": .name(report.reference),
        ]
        if let status = report.status { attributes["status"] = .int(status) }
        if let code = report.networkCode { attributes["network_code"] = .int(code) }
        let message = report.succeeded ? "request answered" : "request failed"
        send(Note(area: "network", message: message, attributes: attributes, isStep: !report.succeeded))
    }
}
