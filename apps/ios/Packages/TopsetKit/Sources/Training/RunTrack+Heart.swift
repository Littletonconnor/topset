import Foundation

// Heart rate: from what the lifter wears, live, or a watch's readings in Health.
extension RunTrack {
    /// Adds a heart rate reading. Ignored while paused, when it isn't a pulse,
    /// or when it is no newer than the last (two sources saying the same beat).
    public mutating func add(bpm: Double, at date: Date) {
        guard pausedAt == nil, (30...250).contains(bpm), date >= startedAt else { return }
        let at = offset(date)
        if let last = beats.last, at <= last.at { return }
        beats.append(RunSplitter.Beat(at: at, bpm: bpm))
    }

    /// The latest heart rate, while it is fresh (from the last 15 seconds).
    public func currentBpm(at date: Date) -> Int? {
        guard let beat = beats.last, seconds(at: date) - beat.at <= 15 else { return nil }
        return Int(beat.bpm.rounded())
    }

    /// The latest heart rate and how many seconds ago it was, from the last
    /// ten minutes: a watch saves one every few minutes.
    public func latestBpm(at date: Date) -> (bpm: Int, age: Double)? {
        guard let beat = beats.last else { return nil }
        let age = max(0, seconds(at: date) - beat.at)
        return age <= 600 ? (Int(beat.bpm.rounded()), age) : nil
    }

    public var avgBpm: Int? {
        beats.isEmpty ? nil : Int((beats.map(\.bpm).reduce(0, +) / Double(beats.count)).rounded())
    }

    public var maxBpm: Int? { beats.map(\.bpm).max().map { Int($0.rounded()) } }
}
