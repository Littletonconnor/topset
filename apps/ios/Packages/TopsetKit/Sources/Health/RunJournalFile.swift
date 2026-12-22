import Foundation
import Store
import Training

/// The run or walk in progress, written to the phone one line at a time as it
/// happens, so closing the app, a crash or an update loses at most the last
/// second. It holds the route, so it stays on the phone, out of backups, and
/// is deleted once the run is saved or discarded.
@MainActor
public final class RunJournalFile {
    private let url: URL
    private var handle: FileHandle?

    public init(url: URL = URL.applicationSupportDirectory.appending(path: "run-in-progress.txt")) {
        self.url = url
    }

    /// Whether a run was left in progress. Cheap enough to ask on every launch.
    public var exists: Bool { FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) }

    /// Everything written so far, or nil when the file can't be read, as
    /// before the phone's first unlock after a restart.
    func text() -> String? {
        do {
            // Decoded leniently: a line cut off mid-character must not lose the rest.
            return String(decoding: try Data(contentsOf: url), as: UTF8.self)
        } catch {
            Diagnostics.report(error, area: "health.run_journal_read")
            return nil
        }
    }

    /// What the run left in progress is, or nil when there's none to read.
    public func header() -> RunJournal.Header? { exists ? text().flatMap { RunJournal.Header($0) } : nil }

    /// Begins the record of a new run, replacing any other.
    func begin(_ header: RunJournal.Header) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            // Readable and writable with the phone locked in a pocket.
            try Data((header.line + "\n").utf8).write(
                to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            var file = url
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try file.setResourceValues(values)
            try open()
        } catch {
            Diagnostics.report(error, area: "health.run_journal_begin")
        }
    }

    /// Goes on writing to the run left in progress, on a new line in case the
    /// last one was cut short.
    func goOn() {
        do {
            try open()
            try handle?.write(contentsOf: Data("\n".utf8))
        } catch {
            Diagnostics.report(error, area: "health.run_journal_open")
        }
    }

    /// Writes one event: a short append to an open file, well under a millisecond.
    func append(_ event: RunEvent) {
        guard let handle else { return }
        do {
            try handle.write(contentsOf: Data((event.line + "\n").utf8))
        } catch {
            // A full phone: the run goes on, only its record stops here.
            self.handle = nil
            Diagnostics.report(error, area: "health.run_journal_write")
        }
    }

    /// Deletes the record: the run is saved, or the lifter discarded it.
    public func remove() {
        try? handle?.close()
        handle = nil
        guard exists else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            Diagnostics.report(error, area: "health.run_journal_remove")
        }
    }

    private func open() throws {
        try? handle?.close()
        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        self.handle = handle
    }
}
