import Foundation

/// Reads the date formats export files use: ISO 8601, Strong's
/// "2024-03-02 07:41:12", Hevy's "2 Mar 2024, 07:41", Fitbod's zoned stamp
/// and MacroFactor's plain date.
struct DateReader {
    private let formatters: [DateFormatter]

    private static let units: [Character: Double] = ["h": 3600, "m": 60, "s": 1]

    /// Fitbod's zoned "2021-12-27 10:02:51 +0000" comes first, so the zone
    /// isn't dropped by a shorter pattern. Slashed dates are read US style.
    private static let patterns = [
        "yyyy-MM-dd HH:mm:ss Z", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "d MMM yyyy, HH:mm", "d MMM yyyy HH:mm",
        "yyyy-MM-dd", "M/d/yyyy H:mm", "M/d/yyyy",
    ]

    init(timeZone: TimeZone) {
        formatters = Self.patterns.map { pattern in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = timeZone
            formatter.dateFormat = pattern
            return formatter
        }
    }

    func date(_ text: String) -> Date? {
        if let date = try? Date(text, strategy: .iso8601) { return date }
        if let date = try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) {
            return date
        }
        return formatters.lazy.compactMap { $0.date(from: text) }.first
    }

    /// A duration as Strong writes it, "1h 5m" or "45m 10s", a clock-style
    /// "1:05:00" or "45:10", or plain seconds.
    static func seconds(_ text: String) -> TimeInterval? {
        if let plain = Double(text) { return plain }
        let clock = text.split(separator: ":").map { Double($0) }
        if clock.count > 1, clock.count <= 3, !clock.contains(nil) {
            return clock.reduce(0) { $0 * 60 + ($1 ?? 0) }
        }
        var total = 0.0
        var number = ""
        for character in text {
            if character.isNumber {
                number.append(character)
            } else if let value = Double(number), let unit = units[character] {
                total += value * unit
                number = ""
            }
        }
        return total > 0 ? total : nil
    }
}
