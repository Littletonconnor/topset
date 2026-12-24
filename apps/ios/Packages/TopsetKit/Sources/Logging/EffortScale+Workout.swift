import Foundation
import Store
import SwiftUI
import Training

/// The scale inside a workout, read from the lifter whose workout it is.
extension EffortScale {
    init(_ athlete: Athlete?) {
        self.init(athlete?.experience)
    }

    /// A progression reason in this scale: "Hit 10, 10 at RPE 9." reads
    /// "Hit 10, 10 with 1 left." for a lifter who counts reps left.
    func reworded(_ reason: String) -> String {
        guard self == .repsLeft else { return reason }
        return RPE.values.reversed().reduce(reason) { text, rpe in
            let number = decimalText(rpe)
            return text.replacingOccurrences(of: " at RPE \(number)", with: " with \(value(rpe)) left")
                .replacingOccurrences(of: "RPE \(number)", with: "\(value(rpe)) left")
        }
    }
}

extension EnvironmentValues {
    /// How this lifter rates a set, set once by the workout.
    @Entry var effortScale: EffortScale = .rpe
}
