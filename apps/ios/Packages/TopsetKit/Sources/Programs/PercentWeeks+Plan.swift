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
}
