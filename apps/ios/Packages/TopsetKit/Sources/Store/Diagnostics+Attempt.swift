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

    /// Records are in what the server sent that this build can't read. They
    /// are left out, so the lifter misses them without knowing.
    static func reportUnreadable(_ count: Int, area: String) {
        guard count > 0 else { return }
        raise(Issue(area: area, kind: "UnreadableRecords", code: nil))
    }

    /// Things in an answer newer than this build, left out: how many, and of which request. Expected on an app
    /// that hasn't been updated, so a note and never an issue.
    static func skipped(endpoint: String, count: Int) {
        note("newer than this build", area: "network", ["endpoint": .name(endpoint), "count": .int(count)])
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
