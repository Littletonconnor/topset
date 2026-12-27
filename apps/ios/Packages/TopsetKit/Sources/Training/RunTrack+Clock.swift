import Foundation

// Its clock.
extension RunTrack {
    public var isPaused: Bool { pausedAt != nil }

    /// Where a clock counting up from zero would have started, for a timer the
    /// system draws. It moves only when a pause ends.
    public var clockStart: Date { startedAt.addingTimeInterval(pausedSeconds) }

    /// Moving time at `date`: pauses so far, and the one running now, left out.
    public func seconds(at date: Date) -> Double {
        let end = pausedAt ?? date
        return max(0, end.timeIntervalSince(startedAt) - pausedSeconds)
    }

    func offset(_ date: Date) -> Double {
        max(0, date.timeIntervalSince(startedAt) - pausedSeconds)
    }
}
