import Foundation
import os

/// Progress photos, kept as files in the app's own folder, with a smaller copy
/// in the lifter's account (`KeptFolder`). They never go in an export, and no
/// friend or AI can see them: the database never hears of them. Each file is named by the day
/// it was taken, so the screen groups them by month without a database row.
public struct ProgressPhotos: Sendable {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "progress-photos")

    /// One photo on disk.
    public struct Photo: Hashable, Sendable, Identifiable {
        public var url: URL
        /// "2026-12-14".
        public var localDate: String
        public var id: URL { url }
        /// "2026-12": the month the screen files it under.
        public var month: String { String(localDate.prefix(7)) }
    }

    let folder: URL

    /// The app's own photos folder, made on first use.
    public init(folder: URL? = nil) {
        let base = URL.applicationSupportDirectory.appending(path: "ProgressPhotos", directoryHint: .isDirectory)
        self.folder = folder ?? base
    }

    /// Every photo, newest first.
    public func all() -> [Photo] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
        return names.filter { $0.hasSuffix(".jpg") }.sorted(by: >).map {
            Photo(url: folder.appending(path: $0), localDate: String($0.prefix(10)))
        }
    }

    /// Saves a photo's JPEG data under the day it was taken. Returns nil
    /// when the phone is out of space, so the screen leaves the grid alone.
    @discardableResult
    public func add(_ jpeg: Data, takenOn localDate: String) -> Photo? {
        let name = "\(localDate)-\(UUID().uuidString).jpg"
        return put(jpeg, as: name) ? Photo(url: folder.appending(path: name), localDate: localDate) : nil
    }

    /// Writes a photo under its file's name: one just added, or one from the account.
    func put(_ jpeg: Data, as name: String) -> Bool {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            excludeFromBackup()
            try jpeg.write(to: folder.appending(path: name), options: [.atomic, .completeFileProtection])
            return true
        } catch {
            Self.log.error("Could not save a progress photo: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "progress-photos.add")
            return false
        }
    }

    /// Keeps the folder out of iCloud and computer backups: the
    /// lifter's account holds the only other copy. A failure is reported, never fatal: losing
    /// the photo would be worse than a missed flag, and the next add tries again.
    func excludeFromBackup() {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = folder
        do {
            try url.setResourceValues(values)
        } catch {
            Self.log.error("Could not keep photos out of backup: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "progress-photos.exclude-backup")
        }
    }

    /// Deletes every photo, as signing out and deleting the account do, so
    /// the next person to sign in on this iPhone never sees them.
    public func deleteAll() {
        guard FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: folder)
        } catch {
            Self.log.error("Could not delete progress photos: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "progress-photos.delete-all")
        }
    }

    /// Deletes a photo here and, with the next sync, in the account.
    public func delete(_ photo: Photo, defaults: UserDefaults = .standard) {
        KeptFileList(defaults).delete(KeptFolder.photoKey(photo.url))
        do {
            try FileManager.default.removeItem(at: photo.url)
        } catch {
            Self.log.error("Could not delete a progress photo: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "progress-photos.delete")
        }
    }
}
