import Foundation
import Store

/// One line of a month's list, newest first: a workout, a planned day that was changed, or on a tapped day the workout
/// its program plans.
enum MonthEntry: Identifiable, Equatable {
    case workout(TrainedMonth.Row)
    case change(OffDays.Row)
    case planned(PlannedRow)

    var id: String {
        switch self {
        case .workout(let row): row.id
        case .change(let row): row.id
        case .planned(let row): row.id
        }
    }

    var date: Date {
        switch self {
        case .workout(let row): row.date
        case .change(let row): row.date
        case .planned(let row): row.date
        }
    }

    static func list(_ workouts: [TrainedMonth.Row], _ changes: [OffDays.Row]) -> [MonthEntry] {
        (workouts.map(Self.workout) + changes.map(Self.change)).sorted { $0.date > $1.date }
    }
}
