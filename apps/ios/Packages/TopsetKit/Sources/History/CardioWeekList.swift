import Foundation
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
            .map { CardioWeekList(id: $0, title: CardioSky.weekName($0, thisMonday: thisMonday), days: $1) }
            .sorted { $0.id > $1.id }
    }
}
