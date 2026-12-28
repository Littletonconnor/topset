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
        var lifts: [String: Calibration]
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

    /// The lift's calibration as remembered for its workout, or read now, once,
    /// when the workout wasn't opened or the lift joined it since.
    func knownCalibration(of exercise: WorkoutExercise, offset: RatingOffset) -> Calibration? {
        let memo = CalibrationMemo.last.flatMap { last in
            last.context === context && last.before == exercise.workout?.startedAt && last.offset == offset.applied
                ? last : nil
        }
        if let known = memo?.lifts[exercise.exerciseID] { return known }
        gathering?.liftsRead += 1
        let read = calibration(of: exercise, offset: offset)
        if let before = exercise.workout?.startedAt, let read {
            CalibrationMemo.last =
                memo ?? .init(context: context, before: before, offset: offset.applied, lifts: [:])
            CalibrationMemo.last?.lifts[exercise.exerciseID] = read
        }
        return read
    }
}
