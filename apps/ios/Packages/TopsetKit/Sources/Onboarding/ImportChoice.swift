import Foundation

/// A file the lifter picked to import: its text and its name.
struct ImportChoice: Hashable, Identifiable, Sendable {
    let fileName: String
    let text: String

    var id: String { fileName + String(text.count) }

    /// Reads a file from the Files picker, which hands out access for the
    /// duration of the read only.
    nonisolated static func load(_ url: URL) throws -> ImportChoice {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let text = String(decoding: data, as: UTF8.self)
        return ImportChoice(fileName: url.lastPathComponent, text: text)
    }
}
