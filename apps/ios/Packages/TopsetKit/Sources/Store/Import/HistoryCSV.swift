/// Splits a CSV export into rows of fields. Handles quoted fields with commas,
/// doubled quotes and line breaks inside them, and files that separate fields
/// with semicolons, as Strong does in some regions.
enum HistoryCSV {
    static func rows(_ text: String) -> [[String]] {
        let body = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let separator = Self.separator(of: body)
        var reader = Reader(separator: separator)
        for character in body { reader.read(character) }
        return reader.finish()
    }

    /// The separator the header line uses most: comma, semicolon or tab.
    private static func separator(of text: String) -> Character {
        let header = text.prefix { $0 != "\n" && $0 != "\r" }
        let counts: [(Character, Int)] = [",", ";", "\t"].map { candidate in
            (candidate, header.filter { $0 == candidate }.count)
        }
        return counts.max { $0.1 < $1.1 }?.0 ?? ","
    }

    private struct Reader {
        let separator: Character
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var quoted = false
        var quoteSeen = false

        init(separator: Character) {
            self.separator = separator
        }

        mutating func read(_ character: Character) {
            if quoted {
                readQuoted(character)
                return
            }
            switch character {
            case "\"" where quoteSeen:
                // A doubled quote inside a quoted field: one literal quote.
                field.append(character)
                quoted = true
            case "\"" where field.isEmpty:
                quoted = true
                quoteSeen = true
            case separator:
                endField()
            case "\n", "\r\n", "\r":
                endRow()
            default:
                field.append(character)
            }
        }

        private mutating func readQuoted(_ character: Character) {
            if character == "\"" {
                quoted = false
            } else {
                field.append(character)
            }
        }

        private mutating func endField() {
            row.append(field)
            field = ""
            quoteSeen = false
        }

        private mutating func endRow() {
            endField()
            if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
            row = []
        }

        mutating func finish() -> [[String]] {
            if !field.isEmpty || !row.isEmpty { endRow() }
            return rows
        }
    }
}
