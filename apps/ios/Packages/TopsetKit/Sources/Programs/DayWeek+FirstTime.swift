import Foundation
import Training

extension DayWeek {
    /// What to do about the lifts with no weight yet, or nil when every lift that runs has one.
    func firstTimeNote(_ effort: EffortScale = .current) -> String? {
        guard running.contains(where: \.firstTime) else { return nil }
        return effort == .rpe
            ? String(
                localized: "Pick a light weight the first time, then rate the set. Topset sets the next one from it.")
            : String(
                localized:
                    "Pick a light weight the first time, then say how many reps you had left. Topset sets the next one from it."
            )
    }
}
