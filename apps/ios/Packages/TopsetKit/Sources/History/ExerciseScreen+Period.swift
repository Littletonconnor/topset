import Foundation

extension ExerciseScreen {
    /// How far back a lift's page looks, as cardio's does: the same switch on the page and on every workout.
    nonisolated enum Period: String, CaseIterable, Hashable, Identifiable, Sendable {
        case month, sixMonths, year, all

        var id: String { rawValue }

        /// A friend's workouts go back 6 months.
        static let friends: [Period] = [.month, .sixMonths]

        var title: String {
            switch self {
            case .month: String(localized: "Month")
            case .sixMonths: String(localized: "6 months")
            case .year: String(localized: "Year")
            case .all: String(localized: "All")
            }
        }

        /// The first moment in it. Six months and a year are whole calendar months with this one last.
        func start(from now: Date = .now, calendar: Calendar = .current) -> Date {
            let months: Int
            let end: Date
            switch self {
            case .month: (months, end) = (1, calendar.startOfDay(for: now))
            case .sixMonths: (months, end) = (5, Self.month(of: now, calendar))
            case .year: (months, end) = (11, Self.month(of: now, calendar))
            case .all: return .distantPast
            }
            return calendar.date(byAdding: .month, value: -months, to: end) ?? end
        }

        /// The range to open on: this one, or the next that goes back to `date`, so a page never opens on nothing.
        func reaching(_ date: Date?, now: Date = .now, calendar: Calendar = .current) -> Period {
            guard let date else { return self }
            let cases = Self.allCases
            let longer = cases.suffix(from: cases.firstIndex(of: self) ?? 0)
            return longer.first { $0.start(from: now, calendar: calendar) <= date } ?? .all
        }

        private static func month(of date: Date, _ calendar: Calendar) -> Date {
            calendar.dateInterval(of: .month, for: date)?.start ?? date
        }
    }
}
