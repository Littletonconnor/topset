import Foundation

/// The dates under a lift's dots: the first and the last while there are few,
/// then the months, so each label has something over it.
nonisolated struct SkyDates: Equatable, Sendable {
    /// "Nov 9" under the first dot; nil when one day is all there is, or the months say it.
    let first: String?
    /// "Dec 21" under the last dot.
    let last: String?
    /// "Mar", "May" where each month starts.
    let months: [Month]

    nonisolated struct Month: Equatable, Identifiable, Sendable {
        let date: Date
        let label: String
        var id: Date { date }
    }

    init(_ lift: LiftDots, now: Date = .now, calendar: Calendar = .current) {
        guard let dates = lift.dates else {
            (first, last, months) = (nil, nil, [])
            return
        }
        let span = dates.upperBound.timeIntervalSince(dates.lowerBound)
        if lift.dots.count > 30, span > 90 * 86_400 {
            // Over more than a year two Marches need their years.
            let style = Date.FormatStyle.dateTime.month(.abbreviated)
            let isLong = span > 366 * 86_400
            months = ChartTicks.dates(in: dates, calendar: calendar).map {
                Month(date: $0, label: $0.formatted(isLong ? style.year() : style))
            }
            (first, last) = (nil, nil)
            return
        }
        func label(_ date: Date) -> String {
            let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
            let isThisYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
            return date.formatted(isThisYear ? style : style.year())
        }
        months = []
        last = label(dates.upperBound)
        first =
            calendar.isDate(dates.lowerBound, inSameDayAs: dates.upperBound) ? nil : label(dates.lowerBound)
    }
}
