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

    /// One zone's time, beside the others.
    public struct Bar: Sendable, Equatable {
        public let zone: Int
        /// Its time over the longest zone's, from 0 to 1.
        public let share: Double
        /// "16 min".
        public let text: String
    }

    /// The time in zones 5 to 1, hardest first. Empty unless there are five and some time in one.
    public static func bars(_ seconds: [Int]) -> [Bar] {
        guard seconds.count == 5, let longest = seconds.max(), longest > 0 else { return [] }
        return seconds.enumerated().reversed().map { index, time in
            Bar(zone: index + 1, share: Double(time) / Double(longest), text: lengthText(Double(time)))
        }
    }

    /// Seconds spent in zones 1 to 5, in order. Each reading holds until the
    /// next, or for `LateHeart.secondsPerReading` when that is further off.
    /// Nil when less than a minute was in any of them.
    public func seconds(_ beats: [RunSplitter.Beat], through end: Double) -> [Int]? {
        var totals = [Double](repeating: 0, count: 5)
        let ends = beats.dropFirst().map(\.at) + [end]
        for (beat, next) in zip(beats, ends) {
            guard let zone = zone(of: beat.bpm) else { continue }
            totals[zone - 1] += min(max(0, next - beat.at), LateHeart.secondsPerReading)
        }
        let whole = totals.map { Int($0.rounded()) }
        return whole.reduce(0, +) >= 60 ? whole : nil
    }
}
