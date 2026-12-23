import Foundation

// Mile time now, from the last stretch of moving.
extension RunTrack {
    /// Seconds per mile (or km) over the last `recentWindow` seconds of moving,
    /// or nil when too little ground was covered to say (standing still). The
    /// window ends at the last distance that arrived by `date`, not at `date`:
    /// steps and fixes come in bursts, and a window sliding on between them
    /// would make the figure swing with every burst.
    public func recentPace(at date: Date) -> Double? {
        guard unitMetres > 0 else { return nil }
        let now = seconds(at: date)
        guard let end = samples.last(where: { $0.end <= now })?.end, now - end <= Self.recentWindow else {
            return nil
        }
        let from = end - Self.recentWindow
        guard from >= 0 else { return nil }
        var covered = 0.0
        for sample in samples.reversed() where sample.end <= end {
            if sample.end <= from { break }
            let share = sample.start >= from ? 1 : (sample.end - from) / max(sample.end - sample.start, 0.001)
            covered += sample.metres * share
        }
        guard covered >= 20 else { return nil }
        return Self.recentWindow / covered * unitMetres
    }
}
