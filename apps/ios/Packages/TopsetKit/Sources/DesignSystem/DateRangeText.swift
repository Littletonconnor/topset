import Foundation

/// A short span of days the way iOS writes it: "Dec 7 – 13", or
/// "Dec 28 – Jan 3" across a month. Uses the phone's calendar and locale.
public enum DateRangeText {
    public static func days(from start: Date, to end: Date) -> String {
        let sameMonth = Calendar.current.isDate(start, equalTo: end, toGranularity: .month)
        let last = sameMonth ? end.formatted(.dateTime.day()) : end.formatted(.dateTime.month(.abbreviated).day())
        return "\(start.formatted(.dateTime.month(.abbreviated).day())) – \(last)"
    }
}
