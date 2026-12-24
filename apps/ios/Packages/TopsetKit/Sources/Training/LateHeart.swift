// Heart rate that reaches Apple Health after a run or walk ended: a watch or
// band often saves its readings minutes later, once its own app syncs.

import Foundation

/// A finished run's heart rate, worked out from readings that came in late.
public struct LateHeart: Sendable, Equatable {
    public var avgBpm: Int
    public var maxBpm: Int
    /// The average during each split, nil where nothing was read.
    public var splits: [Int?]
    /// How many readings it came from.
    public var readings: Int
    /// Seconds in heart rate zones 1 to 5; nil when no zones were given.
    public var zoneSeconds: [Int]?

    /// How long after a run its readings are still looked for: a band out of
    /// reach of its phone can take days to sync.
    public static let days = 7
    /// The longest stretch one reading may stand for, in seconds: fewer than
    /// one per this would pass a stray reading off as the run's average.
    public static let secondsPerReading = 300.0

    /// Nil when the run holds too few readings to average. `beats` are seconds from its
    /// start, `seconds` its length, `splits` each split's length in order.
    public init?(beats: [RunSplitter.Beat], seconds: Double, splits: [Double], zones: HeartZones? = nil) {
        let during = beats.filter { $0.at >= 0 && $0.at <= seconds && (30...250).contains($0.bpm) }
        guard Double(during.count) * Self.secondsPerReading >= seconds,
            let average = Self.average(during), let highest = during.map(\.bpm).max()
        else { return nil }
        avgBpm = average
        maxBpm = Int(highest.rounded())
        readings = during.count
        zoneSeconds = zones?.seconds(during.sorted { $0.at < $1.at }, through: seconds)
        var start = 0.0
        self.splits = splits.map { length in
            defer { start += length }
            return Self.average(during.filter { $0.at >= start && $0.at < start + length })
        }
    }

    private static func average(_ beats: [RunSplitter.Beat]) -> Int? {
        beats.isEmpty ? nil : Int((beats.map(\.bpm).reduce(0, +) / Double(beats.count)).rounded())
    }
}
