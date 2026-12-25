import Foundation

extension ExerciseScreen {
    /// How far back the chart looks.
    enum Period: String, CaseIterable, Identifiable {
        case threeMonths = "3M"
        case sixMonths = "6M"
        case year = "1Y"
        case all = "All"
        var id: String { rawValue }

        /// Months back, or nil for every session.
        var months: Int? {
            switch self {
            case .threeMonths: 3
            case .sixMonths: 6
            case .year: 12
            case .all: nil
            }
        }

        /// "6 months", "1 year", "all time": the chart card's label after the metric.
        var words: String {
            switch self {
            case .threeMonths: String(localized: "3 months")
            case .sixMonths: String(localized: "6 months")
            case .year: String(localized: "1 year")
            case .all: String(localized: "all time")
            }
        }

        /// "6 months" or "All time", on its row in the menu.
        var menuTitle: String { self == .all ? String(localized: "All time") : words }

        /// The ranges that show something different for a lift first done on
        /// `first`: each one shorter than its history, then All. None while All is the only one.
        static func available(since first: Date?, now: Date = .now) -> [Period] {
            guard let first else { return [] }
            let shorter = allCases.filter { $0.months != nil && $0.start(from: now) > first }
            return shorter.isEmpty ? [] : shorter + [.all]
        }

        func start(from now: Date = .now) -> Date {
            guard let months else { return .distantPast }
            return Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
        }
    }
}
