// The same run recorded twice: an Apple Watch and Strava, or Strava and
// Topset's own tracking, both saving one outing to Apple Health.

import Foundation

/// Tells two recordings of one run apart from two runs.
public enum RunMatch {
    /// Starts this close are the same outing: apps start their clocks at slightly different taps.
    public static let startWindow = 120.0
    /// Distances this close are the same route: GPS on a watch and a phone differ by a few percent.
    public static let distanceShare = 0.05

    /// True when two runs started within two minutes of each other and
    /// measured within 5 percent of the same distance.
    public static func same(_ first: (start: Date, metres: Double), _ second: (start: Date, metres: Double)) -> Bool {
        guard first.metres > 0, second.metres > 0 else { return false }
        let apart = abs(first.start.timeIntervalSince(second.start))
        let longer = max(first.metres, second.metres)
        return apart <= startWindow && abs(first.metres - second.metres) / longer <= distanceShare
    }
}
