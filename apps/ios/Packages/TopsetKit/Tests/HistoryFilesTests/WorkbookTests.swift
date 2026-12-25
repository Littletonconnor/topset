import Foundation
import Testing

@testable import HistoryFiles

@Suite("Workbook")
struct WorkbookTests {
    /// A MacroFactor-style export as Excel writes it, deflated: a "Quick
    /// Export" sheet first, then "Workout Log" with dates as day serials and
    /// the workout's length in an elapsed-time format, in pounds.
    static let macroFactor: Data = {
        let lines = [
            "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",
        ]
        return Data(base64Encoded: lines.joined()) ?? Data()
    }()

    /// A workbook whose files are stored, not deflated, so a test can write
    /// its cells in place.
    static func stored(sheets: [(name: String, xml: String)], strings: [String] = [], styles: String? = nil) -> Data {
        let listing = sheets.enumerated().map { index, sheet in
            "<sheet name=\"\(sheet.name)\" sheetId=\"\(index + 1)\" r:id=\"rId\(index + 1)\"/>"
        }
        let relations = sheets.indices.map { index in
            "<Relationship Id=\"rId\(index + 1)\" Type=\"worksheet\" Target=\"worksheets/sheet\(index + 1).xml\"/>"
        }
        var files: [(String, String)] = [
            (
                "xl/workbook.xml",
                "<workbook xmlns:r=\"r\"><sheets>\(listing.joined())</sheets></workbook>"
            ),
            ("xl/_rels/workbook.xml.rels", "<Relationships>\(relations.joined())</Relationships>"),
            ("xl/sharedStrings.xml", "<sst>" + strings.map { "<si><t>\($0)</t></si>" }.joined() + "</sst>"),
        ]
        if let styles { files.append(("xl/styles.xml", styles)) }
        for (index, sheet) in sheets.enumerated() {
            files.append(
                ("xl/worksheets/sheet\(index + 1).xml", "<worksheet><sheetData>\(sheet.xml)</sheetData></worksheet>"))
        }
        return StoredZip.make(files)
    }

    @Test("sheets come in workbook order with their names")
    func sheetNames() throws {
        let book = try Workbook(Self.macroFactor)
        #expect(book.sheets.map(\.name) == ["Quick Export", "Workout Log"])
    }

    @Test("shared strings, numbers, a date serial and an elapsed time read as the sheet shows them")
    func cells() throws {
        let book = try Workbook(Self.macroFactor)
        let rows = try book.rows(try #require(book.sheets.last))
        #expect(rows.first?.prefix(4) == ["Date", "Workout Duration", "Workout", "Exercise"])
        #expect(rows.count == 3)
        #expect(
            rows[1] == [
                "2026-12-01", "3600", "Full Body (Day 1)", "Bench Press (Barbell)", "", "Warm-Up Set", "135", "5",
            ])
        #expect(rows[2].last == "2")
    }

    @Test("a skipped cell leaves its column empty, inline strings and booleans read as text")
    func sparseRow() throws {
        let xml = """
            <row r="1"><c r="A1" t="inlineStr"><is><t>Squat</t></is></c><c r="C1" t="b"><v>1</v></c></row>
            <row r="2"></row>
            <row r="3"><c r="B3"><v>61.25</v></c></row>
            """
        let book = try Workbook(Self.stored(sheets: [("Sets", xml)]))
        let rows = try book.rows(try #require(book.sheets.first))
        #expect(rows == [["Squat", "", "TRUE"], ["", "61.25"]])
    }

    @Test("rich text joins its runs and leaves phonetic guides out")
    func richText() throws {
        let xml = #"<row r="1"><c r="A1" t="s"><v>0</v></c></row>"#
        var data = Self.stored(sheets: [("Sets", xml)])
        data = StoredZip.replacing(
            "xl/sharedStrings.xml", in: data,
            with: "<sst><si><r><t>Bench </t></r><r><t>Press</t></r><rPh><t>x</t></rPh></si></sst>")
        let book = try Workbook(data)
        #expect(try book.rows(try #require(book.sheets.first)) == [["Bench Press"]])
    }

    @Test("column letters count from A as zero")
    func columns() {
        #expect(Workbook.column("A1") == 0)
        #expect(Workbook.column("Z9") == 25)
        #expect(Workbook.column("AB12") == 27)
        #expect(Workbook.column("12") == nil)
    }

    @Test("a file that is not a workbook is damaged")
    func notAWorkbook() {
        #expect(throws: Workbook.Problem.damaged) { try Workbook(Data("Date,Exercise".utf8)) }
        #expect(throws: Workbook.Problem.damaged) { try Workbook(StoredZip.make([("hello.txt", "hi")])) }
    }
}

/// Writes a zip with stored entries, the simplest the format allows.
enum StoredZip {
    static func make(_ files: [(String, String)]) -> Data {
        var out: [UInt8] = []
        var central: [UInt8] = []
        for (name, text) in files {
            let body = Array(text.utf8)
            let nameBytes = Array(name.utf8)
            let offset = UInt32(out.count)
            out += le32(0x0403_4B50) + le16(20) + le16(0) + le16(0) + le16(0) + le16(0) + le32(0)
            out += le32(UInt32(body.count)) + le32(UInt32(body.count)) + le16(UInt16(nameBytes.count)) + le16(0)
            out += nameBytes + body
            central += le32(0x0201_4B50) + le16(20) + le16(20) + le16(0) + le16(0) + le16(0) + le16(0) + le32(0)
            central += le32(UInt32(body.count)) + le32(UInt32(body.count)) + le16(UInt16(nameBytes.count))
            central += le16(0) + le16(0) + le16(0) + le16(0) + le32(0) + le32(offset) + nameBytes
        }
        let start = UInt32(out.count)
        out += central
        out += le32(0x0605_4B50) + le16(0) + le16(0) + le16(UInt16(files.count)) + le16(UInt16(files.count))
        out += le32(UInt32(central.count)) + le32(start) + le16(0)
        return Data(out)
    }

    /// The same archive with one file's text swapped, rebuilt from scratch.
    static func replacing(_ name: String, in data: Data, with text: String) -> Data {
        guard let archive = try? ZipArchive(data) else { return data }
        let files = archive.names.sorted().map { entry in
            (entry, entry == name ? text : String(decoding: (try? archive.file(entry)) ?? Data(), as: UTF8.self))
        }
        return make(files)
    }

    private static func le16(_ value: UInt16) -> [UInt8] { [UInt8(value & 0xFF), UInt8(value >> 8)] }
    private static func le32(_ value: UInt32) -> [UInt8] { le16(UInt16(value & 0xFFFF)) + le16(UInt16(value >> 16)) }
}
