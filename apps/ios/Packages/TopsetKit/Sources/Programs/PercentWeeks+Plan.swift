import Contracts
import DesignSystem
import Foundation
import Store
import Training

extension PercentWeeks {
    /// A lift's weights over the weeks its max holds for, as the plan has them.
    init(_ exerciseID: String, weeks: [ProgramSpec.PercentWeek]) {
        self.init(
            Catalog.name(exerciseID),
            weeks: weeks.map { week in
                Week(
                    number: week.week, percent: "\(decimalText(week.pct))%", weight: loadText(week.loadLb),
                    load: week.loadLb, isLighter: week.isLighter)
            })
    }

    /// The same weeks as loading pins, for the top of a page: a heavier week stands taller.
    static func pins(_ weeks: [ProgramSpec.PercentWeek]) -> [PlatePins.Pin] {
        zip(weeks, plates(weeks.map(\.loadLb))).map { week, plates in
            let (name, load) = (String(localized: "Week \(week.week)"), loadLabel(week.loadLb))
            return PlatePins.Pin(
                id: "\(week.week)", label: name, detail: load, done: plates, spoken: "\(name), \(load)",
                isEasy: week.isLighter)
        }
    }
}
