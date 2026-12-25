import Foundation
import WatchSync

/// Where the Watch keeps its log between launches.
struct WristFile {
    private var url: URL { URL.applicationSupportDirectory.appending(path: "wrist-log.json") }

    /// Nil on first launch, or when the file can't be read: the phone sends everything again.
    func read() -> WristLog? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WristLog.self, from: data)
    }

    /// False when it could not be saved.
    func write(_ log: WristLog) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(log).write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
