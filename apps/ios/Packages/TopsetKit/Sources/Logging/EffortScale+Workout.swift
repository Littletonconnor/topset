import Store
import SwiftUI
import Training

/// The scale inside a workout, read from the lifter whose workout it is.
extension EffortScale {
    init(_ athlete: Athlete?) {
        self.init(athlete?.experience)
    }

    /// How the plan's effort reads to this lifter; nil once they chose never to be asked for theirs.
    static func planned(for athlete: Athlete?) -> EffortScale? {
        guard let athlete else { return .rpe }
        return athlete.effort
    }
}

extension EnvironmentValues {
    /// How this lifter rates a set, set once by the workout.
    @Entry var effortScale: EffortScale = .rpe
    /// How a set's target names its effort; nil leaves the effort out.
    @Entry var plannedEffort: EffortScale? = .rpe
}
