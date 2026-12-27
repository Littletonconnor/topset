import Foundation

/// How far back a cardio page looks, as Apple Health's own charts let you choose.
nonisolated enum CardioSpan: String, CaseIterable, Hashable, Identifiable, Sendable {
    case week, month, sixMonths, year, all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: String(localized: "Week")
        case .month: String(localized: "Month")
        case .sixMonths: String(localized: "6 months")
        case .year: String(localized: "Year")
        case .all: String(localized: "All")
        }
    }

    /// Under the big number, what it covers. All of it says since when instead.
    var name: String {
        switch self {
        case .week: String(localized: "This week")
        case .month: String(localized: "Last 30 days")
        case .sixMonths: String(localized: "Last 6 months")
        case .year: String(localized: "Last 12 months")
        case .all: String(localized: "So far")
        }
    }

    /// "148 last week": what the same length of time held before. Six months are
    /// set against the same ones a year ago, since summer and winter differ.
    func before(_ amount: String) -> String {
        switch self {
        case .week: String(localized: "\(amount) last week")
        case .month: String(localized: "\(amount) the month before")
        case .sixMonths: String(localized: "\(amount) a year ago")
        case .year: String(localized: "\(amount) the year before")
        case .all: ""
        }
    }

    /// After a gain: "1,110 more" "than last week".
    var than: String {
        switch self {
        case .week: String(localized: "than last week")
        case .month: String(localized: "than the month before")
        case .sixMonths: String(localized: "than a year ago")
        case .year: String(localized: "than the year before")
        case .all: ""
        }
    }
}
