import Foundation
import ImageIO
import Observation
import UniformTypeIdentifiers
import os

/// The lifter's own photo, shown in a circle wherever their avatar appears.
/// One small JPEG in the app's own folder, with a copy in the lifter's account
/// (`SyncService.exchangeFiles`). Friends see it only while it is shown to them
/// (`FriendsBook.setShowsPhoto`); it is never exported and never shown to an AI. Until one is set, the person symbol stays.
/// One copy for the whole app, so Account's picker and every avatar agree.
@MainActor
@Observable
public final class ProfilePhoto {
    public static let shared = ProfilePhoto()
    private static let log = Logger(subsystem: "app.topset.Topset", category: "profile-photo")
    /// The longest side, in pixels, of the saved photo: sharp in a 96 pt circle at 3×.
    nonisolated static let maxPixels = 320

    /// The saved JPEG, or nil while the symbol shows.
    public private(set) var jpeg: Data?
    /// The same version the server gives these bytes; nil with no photo.
    var version: String? { jpeg.map { KeptText.version(of: $0) } }
    /// What the account keeps it under.
    static let accountName = "avatar"
    /// There is a photo, but the app started while the phone was locked and can't read it yet.
    var isLocked: Bool { jpeg == nil && FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) }
    let folder: URL
    private var file: URL { folder.appending(path: "avatar.jpg") }

    private let defaults: UserDefaults

    init(folder: URL? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.folder =
            folder ?? URL.applicationSupportDirectory.appending(path: "ProfilePhoto", directoryHint: .isDirectory)
        jpeg = try? Data(contentsOf: file)
    }

    /// Scales a picked photo down to a small square JPEG, off the main actor,
    /// and saves it. Returns false when the data is no image or the phone is
    /// out of space, so the photo already set stays.
    @discardableResult
    public func set(_ picked: Data) async -> Bool {
        let scaled = await Task.detached(priority: .userInitiated) { ProfilePhoto.square(picked) }.value
        guard let small = scaled else {
            Self.log.error("Could not read a picked profile photo")
            return false
        }
        KeptFileList(defaults).keep(Self.accountName)
        return save(small)
    }

    /// The lifter removes their photo, here and, with the next sync, from their account.
    public func delete() {
        KeptFileList(defaults).delete(Self.accountName)
        remove()
    }

    /// Reads a photo the phone was locked for when the app started.
    func readIfLocked() {
        if isLocked { jpeg = try? Data(contentsOf: file) }
    }

    /// Keeps the photo picked on the lifter's other phone, byte for byte.
    func adopt(_ jpeg: Data) {
        guard Self.square(jpeg) != nil else { return }
        save(jpeg)
    }

    @discardableResult
    private func save(_ small: Data) -> Bool {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            excludeFromBackup()
            try small.write(to: file, options: [.atomic, .completeFileProtection])
            jpeg = small
            Diagnostics.note("profile photo set", area: "profile-photo")
            return true
        } catch {
            Self.log.error("Could not save the profile photo: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "profile-photo.set")
            return false
        }
    }

    /// Takes the photo away; the person symbol shows again. Signing out and
    /// deleting the account call this too, so the next person never sees it.
    public func remove() {
        jpeg = nil
        guard FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: folder)
        } catch {
            Self.log.error("Could not delete the profile photo: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "profile-photo.remove")
        }
    }

    /// Keeps the photo out of iCloud and computer backups, like progress photos.
    private func excludeFromBackup() {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = folder
        do {
            try url.setResourceValues(values)
        } catch {
            let reason = error.localizedDescription
            Self.log.error("Could not keep the profile photo out of backup: \(reason, privacy: .public)")
            Diagnostics.report(error, area: "profile-photo.exclude-backup")
        }
    }

    /// The centre square of `data`, upright and at most `maxPixels` a side, as
    /// JPEG. Nil when `data` is no image. Decodes a thumbnail, never the full
    /// photo, so a 48-megapixel picture costs no more than a small one.
    nonisolated static func square(_ data: Data, maxPixels: Int = maxPixels) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            width > 0, height > 0
        else { return nil }
        // The short side lands on maxPixels, so the centre square needs no upscaling;
        // a picture already smaller keeps its own size.
        let scaled = Double(max(width, height)) * Double(maxPixels) / Double(min(width, height))
        let longSide = min(scaled, Double(max(width, height)))
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(longSide.rounded(.up)),
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let side = min(thumbnail.width, thumbnail.height)
        let crop = CGRect(
            x: (thumbnail.width - side) / 2, y: (thumbnail.height - side) / 2, width: side, height: side)
        guard let square = thumbnail.cropping(to: crop) else { return nil }
        let out = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                out as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(
            destination, square, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return out as Data
    }
}
