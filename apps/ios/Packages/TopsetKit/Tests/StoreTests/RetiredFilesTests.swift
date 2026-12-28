import Foundation
import Testing

@testable import Store

@Suite("Files the app no longer keeps")
struct RetiredFilesTests {
    @Test("progress photos go, everything beside them stays, and a phone without any is left alone")
    func removes() async throws {
        let files = FileManager.default
        let support = files.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        for name in ["ProgressPhotos", "RunRoutes"] {
            let folder = support.appending(path: name, directoryHint: .isDirectory)
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data([1]).write(to: folder.appending(path: "a"))
        }
        await RetiredFiles.remove(from: support)
        #expect(try files.contentsOfDirectory(atPath: support.path(percentEncoded: false)) == ["RunRoutes"])
        await RetiredFiles.remove(from: support)
        #expect(try files.contentsOfDirectory(atPath: support.path(percentEncoded: false)) == ["RunRoutes"])
    }
}
