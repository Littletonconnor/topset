import Store
import SwiftUI
import Training

/// The scale inside a workout, read from the lifter whose workout it is.
extension EffortScale {
    init(_ athlete: Athlete?) {
        self.init(athlete?.experience)
    }
}

extension EnvironmentValues {
    /// How this lifter rates a set, set once by the workout.
    @Entry var effortScale: EffortScale = .rpe
}
