import DesignSystem
import Foundation
import Store

/// A week when every workout the lifter planned is done: what their full
/// bar's page says. The bar empties on Monday, and this goes with it.
struct FullBar: Equatable, Identifiable {
    /// The week's Monday, "2026-12-21".
    let id: String
    let bar: PersonBar
    /// "Dec 21 – 27".
    let dates: String
    /// How far the lifter has walked and run.
    let metres: Double
    /// Friends whose own bar is full too.
    let others: [PersonBar]

    /// Nil until every workout the lifter planned is on their bar.
    init?(_ week: FriendsWeek, monday: String) {
        guard let mine = week.bars.first(where: \.me), mine.isFull else { return nil }
        id = monday
        bar = mine
        dates =
            LocalDate.date(from: monday).flatMap { start in
                Calendar.current.date(byAdding: .day, value: 6, to: start).map { end in
                    (start..<end).formatted(.interval.month(.abbreviated).day())
                }
            } ?? ""
        metres = week.walkers.first { $0.id == mine.id }?.metres ?? 0
        others = week.bars.filter { !$0.me && $0.isFull }
    }
}
