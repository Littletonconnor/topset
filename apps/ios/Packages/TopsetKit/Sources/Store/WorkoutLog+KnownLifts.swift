import Foundation
import SwiftData
import Training

/// Where Topset stands on each lift of the workout on screen, read when it
/// opens or its lifts change. Like the rating offset, it reads only sessions
/// from before the workout, so logging never changes the answer, and a tap
/// reads it here in place of months of sets.
@MainActor
enum CalibrationMemo {
    struct Known {
        let context: ModelContext
        let before: Date
        let offset: Double
        /// By exercise id; a lift the catalog doesn't know has none.
        let lifts: [String: Calibration]
    }

    static var last: Known?
}

extension WorkoutLog {
    /// Topset is still finding this lift's weight, so its sets move their own
    /// loads both ways. For a set logged with no workout page to ask.
    public func isUnsure(of exercise: WorkoutExercise) -> Bool {
        let known = knownCalibration(of: exercise, offset: tapOffset(for: exercise.workout))
        return (known?.state ?? .calibrated) != .calibrated
    }

    /// The lift's calibration as remembered for its workout, or read now when
    /// the workout wasn't opened or the lift joined it since.
    func knownCalibration(of exercise: WorkoutExercise, offset: RatingOffset) -> Calibration? {
        if let last = CalibrationMemo.last, last.context === context, last.before == exercise.workout?.startedAt,
            last.offset == offset.applied, let known = last.lifts[exercise.exerciseID]
        {
            return known
        }
        return calibration(of: exercise, offset: offset)
    }
}
