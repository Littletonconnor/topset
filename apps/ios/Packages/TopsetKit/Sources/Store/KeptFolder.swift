import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The lifter's progress photos and run routes as the account knows them: a
/// key for each file, its bytes, and where the bytes of one from the account go.
struct KeptFolder: Sendable {
    private static let photoStart = "photo/"
    private static let routeStart = "route/"
    /// The longest side of the copy the account keeps: sharp on any iPhone, about 300 KB.
    static let maxPixels = 1600

    let photos: ProgressPhotos
    let routes: RunRouteFiles

    init(photos: ProgressPhotos = ProgressPhotos(), routes: RunRouteFiles = RunRouteFiles()) {
        self.photos = photos
        self.routes = routes
    }

    static func photoKey(_ url: URL) -> String { photoStart + url.lastPathComponent }
    static func routeKey(workoutID: String, exerciseID: String) -> String { "\(routeStart)\(workoutID)/\(exerciseID)" }

    /// Every file here. None carries a version: a photo or a route never changes once it is made.
    @concurrent
    func here() async -> [String: String?] {
        let keys =
            photos.all().map { Self.photoKey($0.url) }
            + routes.all().map { Self.routeKey(workoutID: $0.workoutID, exerciseID: $0.exerciseID) }
        return Dictionary(keys.map { ($0, nil) }) { first, _ in first }
    }

    /// What to send for a file; nil when it can't be read now, as with the phone locked.
    @concurrent
    func bytes(of key: String) async -> Data? {
        guard let url = url(of: key), let data = try? Data(contentsOf: url) else { return nil }
        guard key.hasPrefix(Self.photoStart) else { return data }
        return Self.small(data) ?? data
    }

    /// Writes a file that came from the account. False when the phone is out of space or the key means nothing here.
    @concurrent
    func write(_ data: Data, as key: String) async -> Bool {
        let parts = Self.parts(key)
        switch parts.first {
        case "photo" where parts.count == 2: return photos.put(data, as: parts[1])
        case "route" where parts.count == 3:
            return routes.put(data, workoutID: parts[1], exerciseID: parts[2])
        default: return false
        }
    }

    /// Deletes a file the lifter deleted on another phone.
    @concurrent
    func remove(_ key: String) async {
        guard let url = url(of: key), FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return
        }
        Diagnostics.attempt { try FileManager.default.removeItem(at: url) }
    }

    private func url(of key: String) -> URL? {
        let parts = Self.parts(key)
        switch parts.first {
        case "photo" where parts.count == 2: return photos.folder.appending(path: parts[1])
        case "route" where parts.count == 3: return routes.file(parts[1], parts[2])
        default: return nil
        }
    }

    /// The parts of a key; none for one that would lead out of its folder.
    private static func parts(_ key: String) -> [String] {
        let parts = key.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        return parts.contains { $0.isEmpty || $0.hasPrefix(".") } ? [] : parts
    }

    /// The photo upright and smaller, as JPEG, without where it was taken. Nil when `data` is no image.
    static func small(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let out = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                out as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(
            destination, image, [kCGImageDestinationLossyCompressionQuality: 0.7] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? out as Data : nil
    }
}
