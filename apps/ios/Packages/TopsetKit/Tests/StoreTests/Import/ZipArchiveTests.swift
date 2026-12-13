import Foundation
import Testing

@testable import Store

@Suite("Zip archive")
struct ZipArchiveTests {
    @Test("an xlsx starts like every zip; a CSV doesn't")
    func recognises() {
        #expect(ZipArchive.isArchive(WorkbookTests.macroFactor))
        #expect(!ZipArchive.isArchive(Data("Date,Exercise,Reps".utf8)))
        #expect(!ZipArchive.isArchive(Data()))
    }

    @Test("stored files read back as written; a missing one is nil")
    func stored() throws {
        let archive = try ZipArchive(StoredZip.make([("a.txt", "alpha"), ("dir/b.xml", "<b/>")]))
        #expect(Set(archive.names) == ["a.txt", "dir/b.xml"])
        #expect(try archive.file("dir/b.xml") == Data("<b/>".utf8))
        #expect(try archive.file("c.txt") == nil)
    }

    @Test("deflated files inflate to their full size")
    func deflated() throws {
        let archive = try ZipArchive(WorkbookTests.macroFactor)
        let workbook = try #require(try archive.file("xl/workbook.xml"))
        #expect(String(decoding: workbook, as: UTF8.self).contains("Workout Log"))
    }

    @Test("a cut-short archive is damaged, not a crash")
    func truncated() {
        let whole = WorkbookTests.macroFactor
        #expect(throws: ZipArchive.Problem.damaged) { try ZipArchive(whole.prefix(whole.count / 2)) }
        #expect(throws: ZipArchive.Problem.damaged) { try ZipArchive(Data([0x50, 0x4B, 0x03, 0x04])) }
    }
}
