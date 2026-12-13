import Foundation

/// The sheets of an Excel workbook (.xlsx) as rows of text, the shape a CSV
/// reads into, so one reader handles both. MacroFactor exports workouts this
/// way. Cells formatted as dates become "2026-12-01 07:30:00" in the
/// workbook's own wall-clock time; cells formatted as times become seconds.
struct Workbook: Sendable {
    enum Problem: Error, Equatable {
        /// Not a workbook, or one Topset can't open.
        case damaged
    }

    struct Sheet: Sendable {
        let name: String
        fileprivate let path: String
    }

    let sheets: [Sheet]
    private let archive: ZipArchive
    private let strings: [String]
    private let formats: CellFormats

    init(_ data: Data) throws(Problem) {
        do {
            archive = try ZipArchive(data)
            guard let book = try archive.file("xl/workbook.xml") else { throw Problem.damaged }
            let rels = try archive.file("xl/_rels/workbook.xml.rels").map { data throws(XMLScanner.Problem) in
                try Self.relations(data)
            }
            let listing = try Self.listing(book)
            sheets = listing.sheets.compactMap { name, id in
                rels?[id].map { Sheet(name: name, path: Self.path($0.target)) }
            }
            let stringsPath = rels?.values.first { $0.type.hasSuffix("/sharedStrings") }.map { Self.path($0.target) }
            strings =
                try archive.file(stringsPath ?? "xl/sharedStrings.xml").map { data throws(XMLScanner.Problem) in
                    try Self.sharedStrings(data)
                } ?? []
            let stylesPath = rels?.values.first { $0.type.hasSuffix("/styles") }.map { Self.path($0.target) }
            let styles = try archive.file(stylesPath ?? "xl/styles.xml")
            formats = try CellFormats(styles: styles, date1904: listing.date1904)
        } catch {
            throw .damaged
        }
    }

    /// The sheet's rows, top to bottom, with empty cells as "" so each field
    /// sits at its column's index. Rows with nothing in them are left out.
    func rows(_ sheet: Sheet) throws(Problem) -> [[String]] {
        guard let data = try? archive.file(sheet.path),
            let rows = try? Self.rows(data, strings: strings, formats: formats)
        else { throw .damaged }
        return rows
    }

    /// A relationship target is relative to xl/, or absolute from the root.
    private static func path(_ target: String) -> String {
        target.hasPrefix("/") ? String(target.dropFirst()) : "xl/" + target
    }

    /// Column letters to a zero-based index: "A1" → 0, "AB12" → 27.
    static func column(_ reference: String) -> Int? {
        var index = 0
        var letters = 0
        for scalar in reference.unicodeScalars {
            let value = Int(scalar.value)
            guard (65...90).contains(value) else { break }
            index = index * 26 + value - 64
            letters += 1
        }
        return letters > 0 ? index - 1 : nil
    }

    /// The sheet names with their relationship ids, and the 1904 date flag.
    private static func listing(_ data: Data) throws(XMLScanner.Problem) -> (sheets: [(String, String)], date1904: Bool)
    {
        var sheets: [(String, String)] = []
        var date1904 = false
        try XMLScanner.scan(data) { event in
            guard case .start(let element, let attributes) = event else { return }
            if element == "sheet", let name = attributes["name"],
                let id = attributes["r:id"] ?? attributes.first(where: { $0.key.hasSuffix(":id") })?.value
            {
                sheets.append((name, id))
            } else if element == "workbookPr" {
                date1904 = ["1", "true"].contains(attributes["date1904"] ?? "")
            }
        }
        return (sheets, date1904)
    }

    struct Relation {
        let type: String
        let target: String
    }

    /// A relationships file: id → type and target.
    private static func relations(_ data: Data) throws(XMLScanner.Problem) -> [String: Relation] {
        var byID: [String: Relation] = [:]
        try XMLScanner.scan(data) { event in
            guard case .start("Relationship", let attributes) = event, let id = attributes["Id"],
                let target = attributes["Target"]
            else { return }
            byID[id] = Relation(type: attributes["Type"] ?? "", target: target)
        }
        return byID
    }

    /// The shared string table. A string with rich-text runs is their text
    /// joined; phonetic guides are left out.
    private static func sharedStrings(_ data: Data) throws(XMLScanner.Problem) -> [String] {
        var strings: [String] = []
        var current = ""
        var inText = false
        var inPhonetic = false
        try XMLScanner.scan(data) { event in
            switch event {
            case .start("si", _): current = ""
            case .start("t", _): inText = !inPhonetic
            case .start("rPh", _): inPhonetic = true
            case .text(let text) where inText: current += text
            case .end("si"): strings.append(current)
            case .end("t"): inText = false
            case .end("rPh"): inPhonetic = false
            default: break
            }
        }
        return strings
    }
}
