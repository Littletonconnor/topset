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
}
