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

        func start(from now: Date = .now) -> Date {
            guard let months else { return .distantPast }
            return Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
        }
    }
}
