import Foundation

extension Workbook {
    /// One worksheet's cells as rows of text. A cell's column comes from its
    /// reference ("C4"), so skipped cells leave their column empty.
    static func rows(_ data: Data, strings: [String], formats: CellFormats) throws(XMLScanner.Problem) -> [[String]] {
        var reader = RowReader(strings: strings, formats: formats)
        try XMLScanner.scan(data) { reader.read($0) }
        return reader.rows
    }

    private struct RowReader {
        let strings: [String]
        let formats: CellFormats
        var rows: [[String]] = []
        private var row: [String] = []
        private var cell: (column: Int, type: String, style: Int)?
        private var value = ""
        private var inValue = false

        init(strings: [String], formats: CellFormats) {
            self.strings = strings
            self.formats = formats
        }

        mutating func read(_ event: XMLScanner.Event) {
            switch event {
            case .start("row", _):
                row = []
            case .start("c", let attributes):
                let column = attributes["r"].flatMap(Workbook.column) ?? row.count
                cell = (column, attributes["t"] ?? "n", attributes["s"].flatMap { Int($0) } ?? 0)
                value = ""
            case .start("v", _), .start("t", _):
                inValue = cell != nil
            case .text(let text) where inValue:
                value += text
            case .end("v"), .end("t"):
                inValue = false
            case .end("c"):
                endCell()
            case .end("row"):
                if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
            default:
                break
            }
        }

        private mutating func endCell() {
            guard let cell else { return }
            while row.count < cell.column { row.append("") }
            let text = self.text(type: cell.type, style: cell.style)
            if row.count == cell.column { row.append(text) } else { row[cell.column] = text }
            self.cell = nil
        }

        private func text(type: String, style: Int) -> String {
            let raw = value.contains(where: \.isWhitespace) ? value.filter { !$0.isWhitespace } : value
            switch type {
            case "s": return Int(raw).flatMap { strings.indices.contains($0) ? strings[$0] : nil } ?? ""
            case "inlineStr", "str": return value
            case "b": return raw == "1" ? "TRUE" : "FALSE"
            case "e": return ""
            case "n": return Double(raw).map { formats.text($0, style: style) } ?? raw
            default: return raw
            }
        }
    }
}
