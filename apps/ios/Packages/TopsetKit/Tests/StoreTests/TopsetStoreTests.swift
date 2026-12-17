import Foundation
import SwiftData
import Testing

@testable import Store

@Suite("TopsetStore")
struct TopsetStoreTests {
    @Test("an in-memory database opens with every model")
    func opensInMemory() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        #expect(container.schema.entities.count == TopsetSchemaV1.models.count)
    }

    /// A folder of its own under the temporary directory, removed by the caller.
    static func folder() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "store-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("a database on disk opens again with every workout in it")
    @MainActor
    func reopens() throws {
        let folder = try Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")
        let aside = folder.appending(path: "Set aside")
        do {
            let container = try TopsetStore.openOnDisk(at: url, setAsideIn: aside)
            container.mainContext.insert(Workout(name: "Push A", startedAt: .now))
            try container.mainContext.save()
        }
        let again = try TopsetStore.openOnDisk(at: url, setAsideIn: aside)
        #expect(try again.mainContext.fetchCount(FetchDescriptor<Workout>()) == 1)
        #expect(!FileManager.default.fileExists(atPath: aside.path(percentEncoded: false)))
    }

    @Test("a database that won't open is set aside whole, never deleted, and a fresh one opens")
    @MainActor
    func setsAside() throws {
        let folder = try Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")
        let aside = folder.appending(path: "Set aside")
        let unreadable = Data("not a database".utf8)
        try unreadable.write(to: url)
        try Data("log".utf8).write(to: folder.appending(path: "default.store-wal"))
        let container = try TopsetStore.openOnDisk(at: url, setAsideIn: aside)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 0)
        let kept = try FileManager.default.contentsOfDirectory(
            at: aside, includingPropertiesForKeys: nil)
        let stamp = try #require(kept.first)
        let names = try FileManager.default.contentsOfDirectory(atPath: stamp.path(percentEncoded: false)).sorted()
        #expect(names.contains("default.store"))
        #expect(names.contains("default.store-wal"))
        #expect(try Data(contentsOf: stamp.appending(path: "default.store")) == unreadable)
    }

    @Test("a database that can't be read, as before the first unlock, is left where it is")
    @MainActor
    func leavesUnreadable() throws {
        let folder = try Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")
        let aside = folder.appending(path: "Set aside")
        try Data("sealed".utf8).write(to: url)
        let path = url.path(percentEncoded: false)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: path) }
        #expect(throws: (any Error).self) { try TopsetStore.readHeader(of: url) }
        #expect(throws: (any Error).self) { try TopsetStore.openOnDisk(at: url, setAsideIn: aside) }
        #expect(FileManager.default.fileExists(atPath: path))
        #expect(!FileManager.default.fileExists(atPath: aside.path(percentEncoded: false)))
    }
}
