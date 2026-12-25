import Foundation

/// Where the Watch keeps its log between launches.
public struct WristFile {
    private let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Nil on first launch, or when the file can't be read: the phone sends everything again.
    public func read() -> WristLog? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WristLog.self, from: data)
    }

    /// False when it could not be saved.
    public func write(_ log: WristLog) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(log).write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
