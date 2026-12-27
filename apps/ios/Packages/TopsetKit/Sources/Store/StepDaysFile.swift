import Foundation

/// How many steps the lifter took each day, by local day ("2026-12-21"), as far
/// back as Apple Health goes. One small file on this iPhone only: steps never
/// sync, never go in a backup or an export, and neither friends nor an AI can
/// see them. It is a file rather than rows because a chart of years reads it whole.
public struct StepDaysFile: Sendable {
    private let file: URL

    public init(folder: URL = .applicationSupportDirectory) {
        file = folder.appending(path: "steps.json")
    }

    /// Every day kept, read off the main actor; empty before any.
    @concurrent
    public func load() async -> [String: Int] { read() }

    /// Adds these days, each replacing what the same day had, off the main actor.
    @concurrent
    public func keep(_ days: [String: Int]) async { write(read().merging(days) { _, new in new }) }

    /// Forgets every day, as signing out and deleting the account do.
    public func remove() {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: file)
        } catch {
            Diagnostics.report(error, area: "steps.remove")
        }
    }

    func write(_ days: [String: Int]) {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(days).write(
                to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            // Set on each write, because an atomic one makes a new file.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var kept = file
            try kept.setResourceValues(values)
        } catch {
            Diagnostics.report(error, area: "steps.save")
        }
    }

    private func read() -> [String: Int] {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return [:] }
        return Diagnostics.attempt { try JSONDecoder().decode([String: Int].self, from: Data(contentsOf: file)) } ?? [:]
    }
}
