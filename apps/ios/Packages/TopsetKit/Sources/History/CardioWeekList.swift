import Foundation
import Store
import Training

/// A week with some cardio, for the page of every workout.
nonisolated struct CardioWeekList: Hashable, Sendable, Identifiable {
    /// The Monday, "2026-12-21".
    let id: String
    /// "This week" or "Dec 7–13".
    let title: String
    /// Newest first.
    let days: [CardioEntry]

    /// Every week with something in it, newest first.
    /// - Parameter days: newest first.
    static func weeks(_ days: [CardioEntry], today: String) -> [CardioWeekList] {
        let thisMonday = LocalDay.weekStart(today)
        return Dictionary(grouping: days) { LocalDay.weekStart($0.id) }
            .map { CardioWeekList(id: $0, title: weekName($0, thisMonday: thisMonday), days: $1) }
            .sorted { $0.id > $1.id }
    }

    /// "This week", "Last week" or "Dec 7–13".
    private static func weekName(_ monday: String, thisMonday: String) -> String {
        switch LocalDay.daysBetween(monday, thisMonday) / 7 {
        case ...0: String(localized: "This week")
        case 1: String(localized: "Last week")
        default: weekText(monday)
        }
    }

    /// "Dec 7–13", "Nov 30–Dec 6".
    static func weekText(_ monday: String) -> String {
        let sunday = LocalDay.adding(6, to: monday)
        let start = LocalDate.date(from: monday) ?? .now
        let end = LocalDate.date(from: sunday) ?? .now
        let from = start.formatted(.dateTime.month(.abbreviated).day())
        let to =
            monday.prefix(7) == sunday.prefix(7)
            ? end.formatted(.dateTime.day()) : end.formatted(.dateTime.month(.abbreviated).day())
        return "\(from)\u{2013}\(to)"
    }
}
