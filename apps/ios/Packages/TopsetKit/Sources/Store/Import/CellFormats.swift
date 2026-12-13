import Foundation

/// What each cell style in a workbook shows its number as. Excel stores a
/// date as days since 1900 (or 1904) and a time as a fraction of a day; only
/// the style says which, so the number is turned back into the text the
/// sheet shows.
struct CellFormats: Sendable {
    enum Kind: Sendable, Equatable {
        case number
        case date
        case dateTime
        /// A time of day or a duration: written out as whole seconds.
        case time
    }

    /// One kind per cell style, in the order styles.xml lists them.
    private let kinds: [Kind]
    private let date1904: Bool

    init(styles: Data?, date1904: Bool) throws(XMLScanner.Problem) {
        self.date1904 = date1904
        kinds = try styles.map { data throws(XMLScanner.Problem) in try Self.kinds(data) } ?? []
    }

    init(kinds: [Kind], date1904: Bool = false) {
        self.kinds = kinds
        self.date1904 = date1904
    }

    func text(_ value: Double, style: Int) -> String {
        switch kinds.indices.contains(style) ? kinds[style] : .number {
        case .number: Self.number(value)
        case .time: String(Int((value * 86_400).rounded()))
        case .date, .dateTime: date(value)
        }
    }

    /// "2026-12-01", or "2026-12-01 07:30:00" when the serial holds a time.
    private func date(_ serial: Double) -> String {
        // Days from each system's day zero to 1970-01-01. The 1900 system
        // counts a 29 February 1900 that never was, so day zero is 30 Dec 1899.
        let seconds = Int(((serial - (date1904 ? 24_107 : 25_569)) * 86_400).rounded())
        let days = Int((Double(seconds) / 86_400).rounded(.down))
        let (year, month, day) = Self.civil(days)
        let text = Self.padded(year, 4) + "-" + Self.padded(month, 2) + "-" + Self.padded(day, 2)
        let time = seconds - days * 86_400
        guard time != 0 else { return text }
        let clock = [time / 3600, time / 60 % 60, time % 60].map { Self.padded($0, 2) }
        return text + " " + clock.joined(separator: ":")
    }

    /// Year, month and day of a count of days since 1970-01-01, in the
    /// proleptic Gregorian calendar (Howard Hinnant's civil_from_days).
    static func civil(_ days: Int) -> (Int, Int, Int) {
        let shifted = days + 719_468
        let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shiftedMonth = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
        let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
        return (yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month, day)
    }

    private static func padded(_ value: Int, _ width: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// Whole numbers without ".0", others as short as they round-trip.
    static func number(_ value: Double) -> String {
        if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
        return String(value)
    }

    /// The kind a number format shows. Built-in formats 14–17, 22 and
    /// 27–36, 50–58 (East Asian dates) are dates; 18–21 and 45–47 are times.
    static func kind(id: Int, code: String?) -> Kind {
        if let code { return kind(code: code) }
        switch id {
        case 14...17, 27...36, 50...58: return .date
        case 22: return .dateTime
        case 18...21, 45...47: return .time
        default: return .number
        }
    }

    /// A custom format's kind from its letters: y or d means a date, h or s a
    /// time. Quoted text, escaped characters and bracketed colours are not
    /// part of the pattern; [h], [mm] and [ss] (elapsed time) are.
    static func kind(code: String) -> Kind {
        var pattern = ""
        var quoted = false
        var escaped = false
        var bracket: String?
        for character in code.lowercased() {
            if escaped {
                escaped = false
            } else if quoted {
                quoted = character != "\""
            } else if var open = bracket {
                if character == "]" {
                    if open.allSatisfy({ "hms".contains($0) }) { pattern += open }
                    bracket = nil
                } else {
                    open.append(character)
                    bracket = open
                }
            } else {
                switch character {
                case "\"": quoted = true
                case "\\": escaped = true
                case "[": bracket = ""
                default: pattern.append(character)
                }
            }
        }
        let hasDate = pattern.contains("y") || pattern.contains("d")
        let hasTime = pattern.contains("h") || pattern.contains("s")
        switch (hasDate, hasTime) {
        case (true, true): return .dateTime
        case (true, false): return .date
        case (false, true): return .time
        case (false, false): return .number
        }
    }

    /// styles.xml: the custom number formats, then each cell style's format.
    private static func kinds(_ data: Data) throws(XMLScanner.Problem) -> [Kind] {
        var codes: [Int: String] = [:]
        var styleFormats: [Int] = []
        var inCellStyles = false
        try XMLScanner.scan(data) { event in
            switch event {
            case .start("numFmt", let attributes):
                if let id = attributes["numFmtId"].flatMap({ Int($0) }), let code = attributes["formatCode"] {
                    codes[id] = code
                }
            case .start("cellXfs", _): inCellStyles = true
            case .end("cellXfs"): inCellStyles = false
            case .start("xf", let attributes) where inCellStyles:
                styleFormats.append(attributes["numFmtId"].flatMap { Int($0) } ?? 0)
            default: break
            }
        }
        return styleFormats.map { kind(id: $0, code: codes[$0]) }
    }
}
