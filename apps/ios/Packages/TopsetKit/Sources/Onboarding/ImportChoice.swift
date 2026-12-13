import Foundation

/// A file the lifter picked to import: its bytes and its name.
struct ImportChoice: Hashable, Identifiable, Sendable {
    let fileName: String
    /// The file's bytes as they came: CSV text or an Excel workbook.
    let data: Data

    var id: String { fileName + String(data.count) }

    /// Reads a file from the Files picker, which hands out access for the
    /// duration of the read only.
    nonisolated static func load(_ url: URL) throws -> ImportChoice {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return ImportChoice(fileName: url.lastPathComponent, data: try Data(contentsOf: url))
    }
}
