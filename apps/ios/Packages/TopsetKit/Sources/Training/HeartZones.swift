// Five heart rate zones as shares of the lifter's max heart rate, the way
// Apple's Workout app and most watches split them.

import Foundation

/// Five heart rate zones from a max heart rate: zone 1 from 50% of max, each
/// next zone 10 points higher, zone 5 from 90%.
public struct HeartZones: Sendable, Equatable {
    public let maxBpm: Double

    /// With no birth year, a 35-year-old's max stands in.
    public static let fallbackAge = 35

    public init(maxBpm: Double) {
        self.maxBpm = maxBpm
    }

    /// 220 minus age, the common estimate until something better is known.
    public init(birthYear: Int?, now: Date, calendar: Calendar = .current) {
        let year = calendar.component(.year, from: now)
        let age = birthYear.map { min(max(year - $0, 13), 100) } ?? Self.fallbackAge
        maxBpm = Double(220 - age)
    }

    /// The zone, 1 to 5, or nil below zone 1.
    public func zone(of bpm: Double) -> Int? {
        guard maxBpm > 0 else { return nil }
        let share = bpm / maxBpm
        guard share >= 0.5 else { return nil }
        return min(5, Int((share - 0.5) / 0.1) + 1)
    }
}
