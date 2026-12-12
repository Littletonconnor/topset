import Foundation
import os

/// An export shared to Topset's share extension, waiting in the App Group
/// until the app opens. The extension can't open the database or the app,
/// so it saves the file here and the app takes it on its next foreground.
public nonisolated enum SharedImport {
    /// Larger than any real export (years of sets are a few megabytes), small
    /// enough for the extension's memory limit.
    public static let maxBytes = 20_000_000

    private static let folderName = "SharedImports"
    private static let log = Logger(subsystem: "app.topset.Topset", category: "import")

    /// The waiting folder in the App Group, or nil without the App Group.
    public static var defaultFolder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshotStore.appGroup)?
            .appending(path: folderName, directoryHint: .isDirectory)
    }

    /// True when the text starts with a header row of at least two columns,
    /// as every export does. A shared note or link is refused before it
    /// reaches the import.
    public static func looksLikeExport(_ data: Data) -> Bool {
        guard !data.isEmpty, data.count <= maxBytes else { return false }
        let head = String(decoding: data.prefix(4096), as: UTF8.self)
        guard let header = head.split(whereSeparator: \.isNewline).first else { return false }
        return header.contains(",") || header.contains("\t") || header.contains(";")
    }

    /// Saves a shared export as the one waiting file, replacing any earlier
    /// one the app hasn't taken. `name` is the shared file's name when it had
    /// one; text shared without a name is saved as a CSV.
    @discardableResult
    public static func save(_ data: Data, named name: String?, in folder: URL? = defaultFolder) throws -> URL {
        guard let folder else { throw CocoaError(.fileNoSuchFile) }
        let files = FileManager.default
        try? files.removeItem(at: folder)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: fileName(name))
        try data.write(to: url, options: .atomic)
        return url
    }

    /// Moves the waiting export out of the App Group into a temporary folder
    /// the import can read at its own pace. Nil when nothing waits.
    public static func take(from folder: URL? = defaultFolder) -> URL? {
        guard let folder else { return nil }
        let files = FileManager.default
        guard let waiting = try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).first
        else { return nil }
        let destination = files.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        do {
            try files.createDirectory(at: destination, withIntermediateDirectories: true)
            let moved = destination.appending(path: waiting.lastPathComponent)
            try files.moveItem(at: waiting, to: moved)
            try? files.removeItem(at: folder)
            return moved
        } catch {
            log.error("Could not take the shared export: \(error.localizedDescription, privacy: .public)")
            try? files.removeItem(at: folder)
            return nil
        }
    }

    /// A safe file name: the shared name's last path part, or a default.
    static func fileName(_ name: String?) -> String {
        let last = (name ?? "").split(separator: "/").last.map(String.init) ?? ""
        let trimmed = last.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != ".", trimmed != ".." else { return "Shared export.csv" }
        return trimmed.contains(".") ? trimmed : trimmed + ".csv"
    }
}
