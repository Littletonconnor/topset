import DesignSystem
import Foundation
import Store
import Training

/// Four weeks of someone's training at the top of their page: a shelf a week, dated, with a kettlebell on each day
/// they trained.
struct FriendWeeks: Equatable {
    /// Workouts in these weeks.
    let total: Int
    /// "Nov 12", the day they last trained, when that is before the last four weeks; nil otherwise.
    let awaySince: String?
    let rack: DayRack

    static let weeks = 4

    /// The four weeks up to this one, or up to their last workout for someone who has been away.
    ///
    /// - Parameter days: "2026-12-18", the days they lifted, in any order; nil comes back without any.
    init?(days: [String], color: PlateColor, now: Date = .now, calendar: Calendar = .current) {
        let today = LocalDate.string(for: now, calendar: calendar)
        // A friend further east can already be on tomorrow, which stands under today.
        let lifted = Set(days.map { min($0, today) })
        guard let last = lifted.max() else { return nil }
        let back = 7 * (Self.weeks - 1)
        let isAway = last < LocalDay.adding(-back, to: LocalDay.weekStart(today))
        let first = LocalDay.adding(-back, to: LocalDay.weekStart(isAway ? last : today))
        let dates = (0..<7 * Self.weeks).map { LocalDay.adding($0, to: first) }
        let named = { (day: String) in
            LocalDate.date(from: day, calendar: calendar)?.formatted(.dateTime.month(.abbreviated).day()) ?? day
        }
        let trained = dates.filter(lifted.contains)

        total = trained.count
        awaySince = isAway ? named(last) : nil
        rack = DayRack(
            days: WeekDays(containing: now).days.map(\.letter),
            shelves: stride(from: 0, to: dates.count, by: 7).map { start in
                let week = dates[start..<start + 7]
                let columns = Array(week.enumerated())
                // The month is named where the rack starts and where a new one does.
                let names = columns.filter { $0.element == first || $0.element.hasSuffix("-01") }
                return .init(
                    id: dates[start],
                    front: .dates(
                        week.map { Int($0.suffix(2)) },
                        names: Dictionary(uniqueKeysWithValues: names.map { ($0.offset, named($0.element)) })),
                    trained: Set(columns.filter { lifted.contains($0.element) }.map(\.offset)), color: color,
                    spoken: "")
            }, now: isAway ? .none : Int(today.suffix(2)).map(DayRack.Now.date) ?? .none,
            spoken: String(localized: "Trained on \(trained.map(named).formatted())"))
    }
}
