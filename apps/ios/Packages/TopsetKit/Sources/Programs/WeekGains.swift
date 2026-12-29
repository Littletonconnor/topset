import DesignSystem
import Foundation
import Store
import Training

/// The lifts that went up, as the week's page shows them: the lifters, what each gained under its own, and the rest in
/// a line.
enum WeekGains {
    typealias Lift = WeeklyCheckIn.LiftResult

    /// The lifts pictured side by side, or the one the week is about when none went up.
    static func picture(_ gains: [Lift], instead lift: String) -> HeaderPicture {
        gains.count > 1
            ? .lifts(gains.prefix(GroundFigures.most).map { WorkoutFloor.Lift($0.exerciseID, sets: 0) })
            : .lifter(gains.first?.exerciseID ?? lift)
    }

    static func figures(_ gains: [Lift]) -> [GroundFigures.Figure] {
        gains.prefix(GroundFigures.most).map {
            .init(id: $0.id, gain: gained($0), title: $0.name, detail: CoachText.set($0.now))
        }
    }

    /// "Also up: Leg Press and Barbell Curl", for the lifts with no room in the picture.
    static func rest(_ gains: [Lift]) -> String? {
        let names = gains.dropFirst(GroundFigures.most).map(\.name)
        return names.isEmpty ? nil : String(localized: "Also up: \(names.formatted(.list(type: .and)))")
    }

    /// "+5 lb", or "+1 rep" at the same weight or a lighter one.
    static func gained(_ lift: Lift) -> String {
        let more = lift.now.loadLb - lift.start.loadLb
        if more > 0 { return "+\(loadLabel(more))" }
        let reps = max(lift.now.reps - lift.start.reps, 1)
        return reps == 1 ? String(localized: "+1 rep") : String(localized: "+\(reps) reps")
    }
}
