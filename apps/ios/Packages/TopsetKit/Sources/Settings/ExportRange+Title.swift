import Store
import SwiftUI

extension ExportRange {
    /// The name in the range menu.
    var title: LocalizedStringKey {
        switch self {
        case .thisMonth: "This month"
        case .lastMonth: "Last month"
        case .lastThreeMonths: "Last 3 months"
        case .thisYear: "This year"
        case .allTime: "All time"
        case .months: "Custom months"
        }
    }
}
