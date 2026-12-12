import Foundation

extension HistoryFile {
    /// A file's first and last workout days, "2024-01-08" and "2026-12-11",
    /// as "Jan 2024 to Dec 2026"; a single month reads once.
    public static func monthSpan(first: String, last: String) -> String {
        let from = monthYear(first)
        let to = monthYear(last)
        return from == to ? from : String(localized: "\(from) to \(to)")
    }

    /// "2024-01-08" as "Jan 2024"; anything else as it was.
    private static func monthYear(_ day: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(identifier: "UTC")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: day) else { return day }
        var style = Date.FormatStyle.dateTime.month(.abbreviated).year()
        style.timeZone = TimeZone(identifier: "UTC") ?? .current
        return date.formatted(style)
    }
}

extension HistoryFile.Summary {
    /// "Jan 2024 to Dec 2026".
    public var monthSpan: String {
        HistoryFile.monthSpan(first: firstDate, last: lastDate)
    }
}
