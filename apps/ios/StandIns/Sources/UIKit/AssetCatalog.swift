import Foundation

/// The pictures in a target's asset catalogs. Linux can't compile a catalog into the target's bundle, so
/// this reads the folders themselves: a picture is there when its image set is, with a file in it.
enum AssetCatalog {
    static func holds(_ name: String, in bundle: Bundle?) -> Bool {
        guard let bundle, let target = target(of: bundle) else { return false }
        return names(under: target).contains(name)
    }

    /// `kit_DesignSystem.resources` in the build folder belongs to `Sources/DesignSystem`.
    private static func target(of bundle: Bundle) -> URL? {
        guard let name = bundle.bundleURL.deletingPathExtension().lastPathComponent.split(separator: "_").last else {
            return nil
        }
        var folder = bundle.bundleURL
        while folder.pathComponents.count > 1 {
            folder.deleteLastPathComponent()
            let target = folder.appending(path: "Sources/\(name)")
            if FileManager.default.fileExists(atPath: target.path) { return target }
        }
        return nil
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var read: [URL: Set<String>] = [:]

    private static func names(under target: URL) -> Set<String> {
        lock.withLock {
            if let names = read[target] { return names }
            let files = FileManager.default.enumerator(at: target, includingPropertiesForKeys: nil)
            let names = Set(
                (files?.allObjects ?? []).compactMap { file -> String? in
                    guard let file = file as? URL, file.lastPathComponent != "Contents.json" else { return nil }
                    let set = file.deletingLastPathComponent()
                    return set.pathExtension == "imageset" ? set.deletingPathExtension().lastPathComponent : nil
                })
            read[target] = names
            return names
        }
    }
}
