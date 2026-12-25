import Contracts
import Foundation
import Training

/// A run, a walk or any other cardio, tracked live, typed on Add past cardio, or brought in from Apple Health.
public struct RunEntry: Sendable {
    /// The catalog exercise it is logged as, "outdoor-run" or "spin-bike".
    public var exerciseID: String
    public var startedAt: Date
    /// 0 when nothing measured a distance, as in a class.
    public var metres: Double
    public var seconds: Double
    public var detail: RunDetailRecord?
    /// Where it went, for one tracked outdoors. Kept on this phone.
    public var route: RunRoute?
    /// Apple Health's id for the run, and the app that recorded it; nil when typed.
    public var health: (id: String, source: String?)?

    public init(
        exerciseID: String, startedAt: Date, metres: Double, seconds: Double, detail: RunDetailRecord? = nil,
        route: RunRoute? = nil, health: (id: String, source: String?)? = nil
    ) {
        self.exerciseID = exerciseID
        self.startedAt = startedAt
        self.metres = metres
        self.seconds = seconds
        self.detail = detail
        self.route = route
        self.health = health
    }

    /// True when there is something to save: some time, and on foot some distance.
    public var isComplete: Bool {
        seconds >= 1 && (metres > 0 || !CardioExercises.isOnFoot(exerciseID))
    }
}
