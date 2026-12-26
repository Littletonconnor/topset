import Foundation
import Store

/// Minutes asleep per night, from Health's sleep samples. Health often holds
/// the same night twice, from the Watch and the phone, so overlapping time is
/// counted once. A night belongs to the day the lifter wakes up: anything that
/// ends after 6 PM counts toward the next day, so a bedtime nap before
/// midnight joins the night it starts.
public enum SleepNights {
    /// Hours added to an end time before taking its date.
    static let dayShiftHours = 6

    /// Asleep minutes keyed by wake day ("2026-12-11").
    public static func minutes(asleep intervals: [DateInterval], calendar: Calendar = .current) -> [String: Double] {
        var nights: [String: Double] = [:]
        for interval in merged(intervals) {
            nights[wakeDay(of: interval, calendar: calendar), default: 0] += interval.duration / 60
        }
        return nights.mapValues { ($0 * 10).rounded() / 10 }
    }

    /// When each night's sleep began, by wake day.
    static func starts(asleep intervals: [DateInterval], calendar: Calendar = .current) -> [String: Date] {
        Dictionary(merged(intervals).map { (wakeDay(of: $0, calendar: calendar), $0.start) }) { min($0, $1) }
    }

    /// The day a stretch of sleep counts toward.
    public static func wakeDay(of interval: DateInterval, calendar: Calendar = .current) -> String {
        LocalDate.string(for: interval.end.addingTimeInterval(TimeInterval(dayShiftHours * 3600)), calendar: calendar)
    }

    /// The union of the intervals, oldest first.
    static func merged(_ intervals: [DateInterval]) -> [DateInterval] {
        var result: [DateInterval] = []
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            if let last = result.last, interval.start <= last.end {
                result[result.count - 1] = DateInterval(start: last.start, end: max(last.end, interval.end))
            } else {
                result.append(interval)
            }
        }
        return result
    }
}
