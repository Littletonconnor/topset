import Foundation
import Testing

@testable import HistoryFiles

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

    @Test("a file claiming more than it could hold is damaged, before any memory is set aside")
    func claimsTooMuch() throws {
        var bytes = [UInt8](StoredZip.make([("xl/workbook.xml", "<workbook/>")]))
        let central = try #require(
            bytes.indices.dropLast(3).first { bytes[$0...($0 + 3)].elementsEqual([0x50, 0x4B, 0x01, 0x02]) })
        bytes[central + 10] = 8  // deflated
        for offset in 24...27 { bytes[central + offset] = 0xFF }  // 4 GB uncompressed
        let archive = try ZipArchive(Data(bytes))
        #expect(throws: ZipArchive.Problem.damaged) { try archive.file("xl/workbook.xml") }
    }
}
