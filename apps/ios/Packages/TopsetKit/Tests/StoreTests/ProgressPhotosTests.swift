import Foundation
import Testing

@testable import Store

@Suite("Progress photos")
struct ProgressPhotosTests {
    let photos = ProgressPhotos(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))

    @Test("photos are kept newest first and filed by month")
    func newestFirst() throws {
        photos.add(Data([1]), takenOn: "2026-11-02")
        photos.add(Data([2]), takenOn: "2026-12-14")
        let all = photos.all()
        #expect(all.map(\.localDate) == ["2026-12-14", "2026-11-02"])
        #expect(all.map(\.month) == ["2026-12", "2026-11"])
    }

    @Test("a deleted photo is gone")
    func deletes() throws {
        let photo = try #require(photos.add(Data([1]), takenOn: "2026-12-14"))
        photos.delete(photo)
        #expect(photos.all().isEmpty)
    }

    @Test("deleting all removes every photo, and does nothing when there are none")
    func deletesAll() {
        photos.deleteAll()
        photos.add(Data([1]), takenOn: "2026-11-02")
        photos.add(Data([2]), takenOn: "2026-12-14")
        photos.deleteAll()
        #expect(photos.all().isEmpty)
        #expect(photos.add(Data([3]), takenOn: "2026-12-15") != nil)
    }

    @Test("the photos folder is left out of iCloud and computer backups")
    func excludedFromBackup() throws {
        photos.add(Data([1]), takenOn: "2026-12-14")
        let values = try photos.folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }
}
