import Contracts
import Foundation
import Store

/// A workout the running program plans on a day still to come, as the calendar lists it.
struct PlannedRow: Identifiable, Equatable {
    /// The program's week it is in, which a tap opens.
    let week: Int
    let dayKey: String
    let date: Date
    /// "Lower".
    let name: String
    /// Its first lift, for the drawing.
    let exerciseID: String
    /// "Back Squat, Romanian Deadlift".
    let lifts: String

    var id: String { "planned-\(week)-\(dayKey)" }

    init(week: Int, day: ProgramDay, date: Date) {
        self.week = week
        self.date = date
        dayKey = day.dayKey
        name = day.name
        exerciseID = day.prescriptions.first?.exerciseID ?? "deadlift"
        lifts = day.prescriptions.prefix(2).map { Catalog.name($0.exerciseID) }.joined(separator: ", ")
    }
}
