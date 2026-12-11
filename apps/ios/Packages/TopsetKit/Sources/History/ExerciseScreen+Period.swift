import Foundation

extension ExerciseScreen {
    /// How far back the chart looks.
    enum Period: String, CaseIterable, Identifiable {
        case threeMonths = "3M"
        case sixMonths = "6M"
        case year = "1Y"
        var id: String { rawValue }

        var months: Int {
            switch self {
            case .threeMonths: 3
            case .sixMonths: 6
            case .year: 12
            }
        }

        func start(from now: Date = .now) -> Date {
            Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
        }
    }
}
