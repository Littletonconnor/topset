import Contracts
import Foundation

/// A run tracked live, typed on Add a past run, or brought in from Apple Health.
public struct RunEntry: Sendable {
    /// Outdoor Run or Treadmill Run.
    public var exerciseID: String
    public var startedAt: Date
    public var metres: Double
    public var seconds: Double
    public var detail: RunDetailRecord?
    /// Apple Health's id for the run, and the app that recorded it; nil when typed.
    public var health: (id: String, source: String?)?

    public init(
        exerciseID: String, startedAt: Date, metres: Double, seconds: Double, detail: RunDetailRecord? = nil,
        health: (id: String, source: String?)? = nil
    ) {
        self.exerciseID = exerciseID
        self.startedAt = startedAt
        self.metres = metres
        self.seconds = seconds
        self.detail = detail
        self.health = health
    }

    /// True when there is a run to save: some distance and some time.
    public var isComplete: Bool { metres > 0 && seconds >= 1 }
}
