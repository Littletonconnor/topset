import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// What goes on a rack of kettlebells: one for each workout, gold for one with a new best.
struct WorkoutRack: Equatable {
    let shelves: [KettlebellShelf]
    /// How many workouts are on it.
    var total: Int { counts.reduce(0, +) }
    private let counts: [Int]

    /// Someone's last three months, a shelf each, this one last.
    ///
    /// - Parameters:
    ///   - days: "2026-12-18", the days they lifted, in any order.
    ///   - bests: the ones with a new best.
    init(days: [String], bests: [String], color: PlateColor, now: Date = .now, calendar: Calendar = .current) {
        let byMonth = Dictionary(grouping: Set(days).sorted()) { $0.prefix(7) }
        let gold = Set(bests)
        let rows = (0..<3).reversed().compactMap { ago -> (String, String, [String])? in
            guard let month = calendar.date(byAdding: .month, value: -ago, to: now) else { return nil }
            let key = LocalDate.string(for: month, calendar: calendar).prefix(7)
            return (String(key), month.formatted(.dateTime.month(.wide)), byMonth[key] ?? [])
        }
        shelves = rows.map { key, name, days in
            KettlebellShelf(id: key, name: name, bells: days.map(gold.contains), color: color)
        }
        counts = rows.map(\.2.count)
    }
}
