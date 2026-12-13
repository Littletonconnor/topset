import Foundation
import UniformTypeIdentifiers
import os

extension SharedImport {
    /// What the share extension did with what it was given.
    public enum Outcome: Sendable, Equatable {
        /// Saved; the import opens when Topset does.
        case saved
        /// Text or a file with no header row, and not a workbook: not an export.
        case notExport
        /// An export larger than `maxBytes`.
        case tooLarge
        /// Nothing could be read, or the App Group is missing.
        case failed
    }

    /// Types the extension reads, most specific first. Its activation rule in
    /// TopsetShare/Info.plist lists the same ones.
    static let readable: [UTType] = [
        UTType("org.openxmlformats.spreadsheetml.sheet"), .commaSeparatedText, .tabSeparatedText, .plainText,
    ].compactMap(\.self)

    /// The extension links no crash reporting, so a failed save is logged on
    /// the phone only, as a fixed phrase.
    private static let log = Logger(subsystem: "app.topset.Topset", category: "share")

    /// Reads the first shared item that is an export and saves it for the app.
    @MainActor
    public static func receive(_ providers: [NSItemProvider], in folder: URL? = defaultFolder) async -> Outcome {
        var sawText = false
        for provider in providers {
            guard
                let type = readable.lazy.compactMap({ wanted in
                    provider.registeredContentTypes.first { $0.conforms(to: wanted) }
                }).first
            else { continue }
            guard let data = await load(type, from: provider) else { continue }
            sawText = true
            guard looksLikeExport(data) else { continue }
            guard data.count <= maxBytes else { return .tooLarge }
            do {
                try save(data, named: provider.suggestedName, in: folder)
                return .saved
            } catch {
                log.error("Could not save the shared export to the App Group")
                return .failed
            }
        }
        return sawText ? .notExport : .failed
    }

    @MainActor
    private static func load(_ type: UTType, from provider: NSItemProvider) async -> Data? {
        await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: type) { data, _ in
                // A provider that can't hand over its bytes is skipped; the next one may.
                continuation.resume(returning: data)
            }
        }
    }
}
