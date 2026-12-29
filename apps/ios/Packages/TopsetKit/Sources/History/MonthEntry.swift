import Foundation
import Store

/// One line of a month's list, newest first: a workout, or a planned day that was changed.
enum MonthEntry: Identifiable, Equatable {
    case workout(TrainedMonth.Row)
    case change(OffDays.Row)

    var id: String {
        switch self {
        case .workout(let row): row.id
        case .change(let row): row.id
        }
    }

    var date: Date {
        switch self {
        case .workout(let row): row.date
        case .change(let row): row.date
        }
    }

    static func list(_ workouts: [TrainedMonth.Row], _ changes: [OffDays.Row]) -> [MonthEntry] {
        (workouts.map(Self.workout) + changes.map(Self.change)).sorted { $0.date > $1.date }
    }

    /// "Workout C", or "Workout C, 2:30 PM" when the day has two by that name.
    static func choice(_ name: String, at start: Date, among names: [String]) -> String {
        names.count { $0 == name } > 1 ? "\(name), \(start.formatted(date: .omitted, time: .shortened))" : name
    }
}
