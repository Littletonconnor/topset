import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import Store

@Suite("Profile photo")
@MainActor
struct ProfilePhotoTests {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test("a picked photo is saved as a small centre square and read back on the next launch")
    func savesSquare() async throws {
        let photo = ProfilePhoto(folder: folder)
        #expect(photo.jpeg == nil)
        let picked = try Self.png(width: 1200, height: 800)
        #expect(await photo.set(picked))
        let saved = try #require(photo.jpeg)
        #expect(try Self.size(of: saved) == [ProfilePhoto.maxPixels, ProfilePhoto.maxPixels])
        #expect(ProfilePhoto(folder: folder).jpeg == saved)
    }

    @Test("a small photo is kept at its own size, never scaled up")
    func smallStaysSmall() throws {
        let picked = try Self.png(width: 100, height: 60)
        let square = try #require(ProfilePhoto.square(picked))
        #expect(try Self.size(of: square) == [60, 60])
    }

    @Test("data that is no image leaves the photo already set")
    func rejectsNonImage() async throws {
        let photo = ProfilePhoto(folder: folder)
        let picked = try Self.png(width: 400, height: 400)
        await photo.set(picked)
        let before = photo.jpeg
        let saved = await photo.set(Data([1, 2, 3]))
        #expect(!saved)
        #expect(photo.jpeg == before)
    }

    @Test("removing the photo brings the symbol back, on this launch and the next")
    func removes() async throws {
        let photo = ProfilePhoto(folder: folder)
        let picked = try Self.png(width: 400, height: 400)
        await photo.set(picked)
        photo.remove()
        #expect(photo.jpeg == nil)
        #expect(ProfilePhoto(folder: folder).jpeg == nil)
        photo.remove()
    }

    @Test("a photo from the lifter's other phone is kept byte for byte, under the server's version")
    func adopts() async throws {
        let picked = try Self.png(width: 400, height: 400)
        let small = try #require(ProfilePhoto.square(picked))
        let photo = ProfilePhoto(folder: folder)
        #expect(photo.version == nil)
        photo.adopt(small)
        #expect(photo.jpeg == small)
        #expect(photo.version?.count == 16)
        photo.adopt(Data([1, 2, 3]))
        #expect(photo.jpeg == small)
    }

    @Test("the photo's folder is left out of iCloud and computer backups")
    func excludedFromBackup() async throws {
        let photo = ProfilePhoto(folder: folder)
        let picked = try Self.png(width: 400, height: 400)
        await photo.set(picked)
        let values = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }

    static func png(width: Int, height: Int) throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: 0.2, green: 0.4, blue: 0.9, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let out = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(out as CFMutableData, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return out as Data
    }

    static func size(of data: Data) throws -> [Int] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        return [image.width, image.height]
    }
}
