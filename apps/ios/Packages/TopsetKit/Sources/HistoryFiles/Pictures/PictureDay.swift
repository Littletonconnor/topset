import Foundation

/// The day a line of a picture names: "Monday, Dec 21, 2026", "21 December",
/// "12/21/26", "Yesterday". A day with no year is the last one that has been.
struct PictureDay {
    let now: Date
    let calendar: Calendar

    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    func read(_ text: String) -> Date? {
        let text = text.lowercased()
        if let match = text.firstMatch(of: #/\b(20\d\d)[-.\/](\d{1,2})[-.\/](\d{1,2})\b/#) {
            return day(Int(match.1), Int(match.2), Int(match.3))
        }
        if let match = text.firstMatch(
            of:
                #/\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s*(\d{1,2})(?:st|nd|rd|th)?\b(?:,?\s*(20\d\d))?/#
        ) {
            return day(match.3.flatMap { Int($0) }, number(match.1), Int(match.2))
        }
        if let match = text.firstMatch(
            of:
                #/\b(\d{1,2})(?:st|nd|rd|th)?\.?\s*(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?(?:,?\s*(20\d\d))?/#
        ) {
            return day(match.3.flatMap { Int($0) }, number(match.2), Int(match.1))
        }
        if let match = text.firstMatch(of: #/(?:^|\s)(\d{1,2})[\/.](\d{1,2})[\/.](\d{4}|\d{2})(?:$|\s|,)/#) {
            return numeric(Int(match.1) ?? 0, Int(match.2) ?? 0, year: Int(match.3) ?? 0)
        }
        if text.contains(#/^\s*today\b/#) { return PictureLog.noon(now, calendar) }
        if text.contains(#/^\s*yesterday\b/#) {
            return calendar.date(byAdding: .day, value: -1, to: PictureLog.noon(now, calendar))
        }
        return nil
    }

    private func number(_ month: Substring) -> Int? { Self.months.firstIndex(of: String(month)).map { $0 + 1 } }

    /// 12/21/26 can only be the 21st; 03/04/26 is read the way the phone's region writes it.
    private func numeric(_ first: Int, _ second: Int, year: Int) -> Date? {
        let year = year < 100 ? 2000 + year : year
        let monthFirst = second > 12 || (first <= 12 && calendar.locale?.region?.identifier == "US")
        return monthFirst ? day(year, first, second) : day(year, second, first)
    }

    private func day(_ year: Int?, _ month: Int?, _ day: Int?) -> Date? {
        guard let month, let day, (1...12).contains(month), (1...31).contains(day) else { return nil }
        let thisYear = calendar.component(.year, from: now)
        func date(_ year: Int) -> Date? {
            let parts = DateComponents(year: year, month: month, day: day, hour: 12)
            guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day else { return nil }
            return date
        }
        let tomorrow = now.addingTimeInterval(86_400)
        guard let year else {
            return date(thisYear).flatMap { $0 > tomorrow ? date(thisYear - 1) : $0 }
        }
        // A workout that hasn't happened yet is a misread.
        return date(year).flatMap { $0 > tomorrow ? nil : $0 }
    }
}
