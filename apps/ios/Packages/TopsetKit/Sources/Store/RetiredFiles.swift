import Foundation

/// Files an earlier version of the app kept and this one has no use for.
public enum RetiredFiles {
    /// Deletes the copies progress photos made, so they stop taking up the
    /// phone's space. The lifter's own photo library is never touched.
    @concurrent
    public static func remove(from support: URL = .applicationSupportDirectory) async {
        let photos = support.appending(path: "ProgressPhotos", directoryHint: .isDirectory)
        guard FileManager.default.fileExists(atPath: photos.path(percentEncoded: false)) else { return }
        Diagnostics.attempt { try FileManager.default.removeItem(at: photos) }
    }
}
