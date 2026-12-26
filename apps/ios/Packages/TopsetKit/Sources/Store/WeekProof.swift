import Foundation
import Training

/// What a week's answer looked at beside the lifting, for its picture and its
/// numbers: two weeks of nights, six weeks of cardio and body weight. What was
/// never recorded is empty.
public struct WeekProof: Hashable, Sendable {
    /// One week of cardio, by its first day.
    public struct Week: Hashable, Sendable {
        public var start: Date
        /// Metres or seconds.
        public var amount: Double
    }

    /// Cardio with a distance for every piece is counted in it, anything else in time.
    public enum Measure: Hashable, Sendable {
        case metres
        case seconds
    }

    public static let nightCount = 14
    public static let weekCount = 6

    /// Minutes asleep on each of the last 14 nights, oldest first; nil for one nothing recorded.
    public var nights: [Double?] = []
    /// The mornings after the first and the last of them.
    public var firstNight: Date
    public var lastNight: Date
    public var sleep: CoachSleep?
    /// Oldest first; empty without any cardio.
    public var weeks: [Week] = []
    public var measure = Measure.metres
    /// Nothing but runs, so they are called that.
    public var isRunning = true
    public var cardio: CoachCardio?
    /// Body weight as it went against a slow gain, for a lifter losing it.
    public var trail: WeightTrailRead?
    /// The lifter is losing weight on purpose.
    public var isLosing = false

    public init(firstNight: Date, lastNight: Date) {
        self.firstNight = firstNight
        self.lastNight = lastNight
    }
}
