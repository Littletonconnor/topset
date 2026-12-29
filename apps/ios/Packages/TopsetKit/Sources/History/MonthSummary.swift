import Foundation

/// The one big line over a month: how many days it was trained, or planned while it is still ahead, and one fact
/// under it. Days, so two workouts on one day count once; never a streak.
struct MonthSummary: Equatable {
    /// "10", or nil with nothing to count.
    let count: String?
    /// "days", "day" for one, or the whole line with nothing to count.
    let unit: String
    /// "1 this week", "3 more than October", "Planned, 3 a week".
    let detail: String?

    /// - Parameters:
    ///   - trained: days trained in the month shown.
    ///   - when: where the month is from today, and what there is to say about it there.
    init(trained: Int, when: When) {
        switch when {
        case .now(let week, let isNew):
            count = trained > 0 ? trained.formatted() : nil
            unit = trained > 0 ? Self.unit(trained) : String(localized: "No workouts yet")
            detail =
                if isNew {
                    String(localized: "Workouts you finish show here.")
                } else {
                    week > 0 ? String(localized: "\(week) this week") : nil
                }
        case .past(let before, let month):
            count = trained > 0 ? trained.formatted() : nil
            unit = trained > 0 ? Self.unit(trained) : String(localized: "No workouts")
            // Fewer days isn't worth a line: nothing about it helps now.
            detail =
                if trained == 0 || before == 0 || trained < before {
                    nil
                } else if trained == before {
                    String(localized: "Same as \(month)")
                } else {
                    String(localized: "\(trained - before) more than \(month)")
                }
        case .ahead(let planned, let weekly):
            count = planned > 0 ? planned.formatted() : nil
            unit = planned > 0 ? Self.unit(planned) : String(localized: "Nothing planned yet")
            detail = planned > 0 ? String(localized: "Planned, \(weekly) a week") : nil
        }
    }

    enum When: Equatable {
        /// Days trained this week, and whether no workout was ever finished.
        case now(week: Int, isNew: Bool)
        /// Days trained the month before it, and that month's name.
        case past(before: Int, month: String)
        /// The days a program plans in it, and in a week.
        case ahead(planned: Int, weekly: Int)
    }

    private static func unit(_ days: Int) -> String {
        days == 1 ? String(localized: "day") : String(localized: "days")
    }
}
