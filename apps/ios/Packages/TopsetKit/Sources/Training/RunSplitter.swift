// How a run's per-mile or per-km splits are worked out from the distance and
// heart rate samples a watch or phone recorded.

/// Splits from a recording: distance samples and heart rate readings, with
/// times in seconds from the run's start.
public enum RunSplitter {
    public struct Distance: Hashable, Sendable {
        public var start: Double
        public var end: Double
        public var metres: Double

        public init(start: Double, end: Double, metres: Double) {
            self.start = start
            self.end = end
            self.metres = metres
        }
    }

    public struct Beat: Hashable, Sendable {
        public var at: Double
        public var bpm: Double

        public init(at: Double, bpm: Double) {
            self.at = at
            self.bpm = bpm
        }
    }

    public struct Split: Hashable, Sendable {
        public var metres: Double
        public var seconds: Double
        public var avgBpm: Int?
    }

    /// One split per whole `unitMetres`, and a last shorter one when at least
    /// 1% of a unit is left. A sample that crosses a split's end is shared
    /// between the two by time, as if run at an even pace. At most 200 splits.
    public static func splits(_ samples: [Distance], beats: [Beat], unitMetres: Double) -> [Split] {
        guard unitMetres > 0 else { return [] }
        var ends: [(metres: Double, at: Double)] = []
        var covered = 0.0
        var boundary = unitMetres
        for sample in samples.sorted(by: { $0.start < $1.start }) where sample.metres > 0 && sample.end >= sample.start
        {
            var left = sample.metres
            var from = sample.start
            while left > 0, covered + left >= boundary, ends.count < 200 {
                let needed = boundary - covered
                let at = from + (sample.end - from) * (needed / left)
                ends.append((boundary, at))
                covered = boundary
                left -= needed
                from = at
                boundary += unitMetres
            }
            covered += left
        }
        var result: [Split] = []
        var previous = (metres: 0.0, at: samples.map(\.start).min() ?? 0)
        for end in ends {
            result.append(split(from: previous, to: end, beats: beats))
            previous = end
        }
        let finish = samples.map(\.end).max() ?? previous.at
        if covered - previous.metres >= unitMetres * 0.01, result.count < 200 {
            result.append(split(from: previous, to: (covered, finish), beats: beats))
        }
        return result.filter { $0.seconds >= 1 }
    }

    private static func split(
        from start: (metres: Double, at: Double), to end: (metres: Double, at: Double), beats: [Beat]
    ) -> Split {
        let inside = beats.filter { $0.at >= start.at && $0.at < end.at }.map(\.bpm)
        let average = inside.isEmpty ? nil : Int((inside.reduce(0, +) / Double(inside.count)).rounded())
        return Split(metres: end.metres - start.metres, seconds: (end.at - start.at).rounded(), avgBpm: average)
    }
}
