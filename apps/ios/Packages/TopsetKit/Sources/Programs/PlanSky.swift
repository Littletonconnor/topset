import Contracts
import DesignSystem
import Store
import SwiftUI

/// The top of a program not started yet: a lifter for each day of its week, its name, and how long it takes.
struct PlanSky: View {
    let plan: ProgramSpec
    let title: String
    let place: SkyPlace
    let light: TrailLight
    /// For a program by percent, its first lift's weights over the next weeks, in place of the days.
    var weeks: [ProgramSpec.PercentWeek] = []

    var body: some View {
        if let lift = plan.percentLifts.first, !weeks.isEmpty {
            let pins = PercentWeeks.pins(weeks)
            header(.plates(pins)) {
                PlatePins.Names(
                    pins, light: light, note: String(localized: "\(Catalog.name(lift))’s heaviest set each week"))
            }
        } else {
            let days = plan.weekLifts
            header(.days(days.map(\.exerciseID))) { WorkoutFloor.Names(days.map(\.name)) }
        }
    }

    private func header(_ picture: HeaderPicture, @ViewBuilder ground: () -> some View) -> some View {
        SkyHeader(picture, place: place, light: light) {
            SkyWords(
                eyebrow: plan.daysAndWeeks, title: title,
                detail: plan.minutesAWorkout.map { String(localized: "About \($0) minutes a workout") })
        } ground: {
            ground()
        }
    }
}
