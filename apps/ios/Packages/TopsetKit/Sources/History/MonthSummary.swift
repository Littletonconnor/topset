import Foundation

/// The count at the top of the month: "9 days" with "this month · 2 this
/// week" beside it on this month, "in November" on a month gone by. Days, so
/// two workouts on one day count once; never a streak.
struct MonthSummary: Equatable {
    /// "9".
    let count: String
    /// "days", or "day" for one.
    let unit: String
    /// "this month · 2 this week", "this month" before the week's first day, or "in November".
    let detail: String
    /// "9 days this month, 2 this week", for VoiceOver.
    let spoken: String

    /// - Parameters:
    ///   - days: days trained in the month shown.
    ///   - week: days trained this week, on this month only; nil on another month.
    init(days: Int, week: Int?, month: Date) {
        count = days.formatted()
        unit = days == 1 ? String(localized: "day") : String(localized: "days")
        if let week, week > 0 {
            detail = String(localized: "this month · \(week) this week")
            spoken = String(localized: "\(count) \(unit) this month, \(week) this week")
        } else if week != nil {
            detail = String(localized: "this month")
            spoken = String(localized: "\(count) \(unit) this month")
        } else {
            let name = month.formatted(.dateTime.month(.wide))
            detail = String(localized: "in \(name)")
            spoken = String(localized: "\(count) \(unit) in \(name)")
        }
    }
}
