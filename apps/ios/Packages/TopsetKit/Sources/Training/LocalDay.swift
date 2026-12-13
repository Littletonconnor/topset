// Calendar weeks start on Monday, in the athlete's own time zone; a program's
// weeks start on its first day, whatever weekday that is. Sessions already
// carry their local date, so the math never touches time zones.
// Ported from packages/training/src/weeks.ts.

/// Date arithmetic on "YYYY-MM-DD" strings, through whole day numbers.
public enum LocalDay {
    /// Days since 1970-01-01, or nil for text that isn't a YYYY-MM-DD date.
    static func number(_ localDate: String) -> Int? {
        let parts = localDate.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
            let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        // Days from civil (Howard Hinnant's algorithm), proleptic Gregorian.
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    /// "2026-12-02" for a day number.
    static func string(_ number: Int) -> String {
        let shifted = number + 719_468
        let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let mp = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * mp + 2) / 5 + 1
        let month = mp < 10 ? mp + 3 : mp - 9
        let year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
        return "\(pad(year, 4))-\(pad(month, 2))-\(pad(day, 2))"
    }

    private static func pad(_ value: Int, _ width: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// The Monday on or before a date: weekStart("2026-12-02") → "2026-11-30".
    public static func weekStart(_ localDate: String) -> String {
        guard let day = number(localDate) else { return localDate }
        // 1970-01-01 was a Thursday, so day 0 has Monday-based index 3.
        let mondayIndex = ((day + 3) % 7 + 7) % 7
        return string(day - mondayIndex)
    }

    /// The first day of the week a date falls in, for weeks that begin on
    /// `firstDay`'s weekday: weekStart("2026-12-16", from: "2026-12-13") → "2026-12-13".
    public static func weekStart(_ localDate: String, from firstDay: String) -> String {
        let offset = daysBetween(firstDay, localDate)
        return adding(-((offset % 7 + 7) % 7), to: localDate)
    }

    /// Whole days from a to b (b − a).
    public static func daysBetween(_ first: String, _ second: String) -> Int {
        (number(second) ?? 0) - (number(first) ?? 0)
    }

    public static func adding(_ days: Int, to localDate: String) -> String {
        guard let day = number(localDate) else { return localDate }
        return string(day + days)
    }
}
