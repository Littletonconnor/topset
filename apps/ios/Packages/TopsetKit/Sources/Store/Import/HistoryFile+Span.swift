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
        guard let date = try? dayStyle.parse(day) else { return day }
        return date.formatted(monthStyle)
    }

    /// Made once, not per row: building formatters in a view body costs frames.
    private static let dayStyle = Date.ISO8601FormatStyle(timeZone: utc).year().month().day()
    private static let monthStyle: Date.FormatStyle = {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).year()
        style.timeZone = utc
        return style
    }()
    private static let utc = TimeZone(identifier: "UTC") ?? .gmt
}

extension HistoryFile.Summary {
    /// "Jan 2024 to Dec 2026".
    public var monthSpan: String {
        HistoryFile.monthSpan(first: firstDate, last: lastDate)
    }
}
