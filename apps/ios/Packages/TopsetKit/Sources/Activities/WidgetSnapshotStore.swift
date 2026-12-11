import Foundation
import WidgetKit
import os

/// The snapshot's one file, in the App Group container the app and the widget
/// extension share. Without the App Group (unsigned simulator builds) there is
/// no container: writes are skipped and widgets show their empty state.
public nonisolated enum WidgetSnapshotStore {
    public static let appGroup = "group.app.topset.Topset"
    static let fileName = "widget-snapshot.json"
    private static let log = Logger(subsystem: "app.topset.Topset", category: "widgets")

    /// The snapshot file in the App Group, or nil without the App Group.
    public static var defaultURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appending(path: fileName)
    }

    /// The last snapshot the app wrote, or `.empty`.
    public static func read(from url: URL? = defaultURL) -> WidgetSnapshot {
        guard let url, let data = try? Data(contentsOf: url),
            let snapshot = try? decoder.decode(WidgetSnapshot.self, from: data)
        else { return .empty }
        return snapshot
    }

    /// Writes the snapshot when it changed, then asks WidgetKit to redraw.
    /// Called from the foreground app, where reloads cost no budget.
    public static func write(_ snapshot: WidgetSnapshot, to url: URL? = defaultURL, reload: Bool = true) {
        guard let url else { return }
        var unchanged = read(from: url)
        unchanged.writtenAt = snapshot.writtenAt
        guard unchanged != snapshot else { return }
        do {
            try encoder.encode(snapshot).write(to: url, options: .atomic)
        } catch {
            log.error("Could not write the widget snapshot: \(error.localizedDescription, privacy: .public)")
            return
        }
        if reload { WidgetCenter.shared.reloadAllTimelines() }
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
