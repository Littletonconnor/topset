import Foundation
import Training

/// How far a lift has come: "22 lb" "since October", or "Same since October". It counts from the month History's
/// own answer does, or from the lift's first workout when it is newer than that. History's list, the card over it
/// and Today all read it here, so a lift has one gain.
public struct LiftGain: Equatable, Sendable {
    /// The number it is about, and where it is now.
    public let measure: LiftMeasure
    public let now: Double
    /// How far it moved in the lifter's unit, above zero for progress, so less help counts up.
    public let progress: Double
    /// Where it was.
    public let start: Double
    /// "October", or "Dec 7" for a lift newer than that.
    public let from: String

    /// A lift not done for this many days says when it last was, instead of how it is going.
    public static let recentDays = 28

    /// "22 lb", "3 reps" or "0:25", for a gain.
    public var gained: String? { progress > 0 ? size : nil }

    /// "22 lb", whichever way it went.
    public var size: String { measure.text(abs(progress)) }

    /// "since October".
    public var since: String { String(localized: "since \(from)") }

    /// "since October" after a gain, or the whole line.
    public var words: String {
        if progress == 0 { return String(localized: "Same \(since)") }
        return progress > 0 ? since : measure.short(size, since: since)
    }

    /// How far, as a share of where it was, so a curl and a squat are judged alike. Weight on a belt or help taken
    /// off is a small part of what was lifted, so those go by the est. max.
    /// - Parameter strength: how far the est. max moved, as a share of where it was.
    public func share(strength: Double?) -> Double {
        switch measure {
        case .added, .help: strength ?? 0
        default: start > 0 ? progress / start : 0
        }
    }

    /// Nil with fewer than two workouts to compare, and for a lift left alone for weeks.
    public init?(_ number: LiftNumber, now: Date, calendar: Calendar = .current) {
        guard let start = Self.start(number, now: now, calendar: calendar) else { return nil }
        self.init(number, start: start.value, from: start.from, now: now, calendar: calendar)
    }

    /// The gain since the end of one month: nil for a lift with no workout by then.
    public init?(_ number: LiftNumber, sinceMonth month: Date, now: Date, calendar: Calendar = .current) {
        guard let start = Self.start(number, month: month, calendar: calendar) else { return nil }
        self.init(number, start: start.value, from: start.from, now: now, calendar: calendar)
    }

    private init?(_ number: LiftNumber, start: Double, from: String, now: Date, calendar: Calendar) {
        guard let latest = number.now, let last = number.line.last?.date, number.line.count > 1,
            let recent = calendar.date(byAdding: .day, value: -Self.recentDays, to: now), last >= recent
        else { return nil }
        measure = number.measure
        self.now = latest
        self.start = start
        self.from = from
        let moved = abs(latest - start)
        progress = moved < 0.01 ? 0 : number.measure.beats(latest, start) ? moved : -moved
    }

    /// The number two months ago, or a month ago for someone newer, else the first one.
    private static func start(
        _ number: LiftNumber, now: Date, calendar: Calendar
    ) -> (value: Double, from: String)? {
        for month in months(before: now, calendar: calendar) {
            if let start = start(number, month: month, calendar: calendar) { return start }
        }
        return number.line.first.map { ($0.value, day($0.date, now: now)) }
    }

    private static func start(
        _ number: LiftNumber, month: Date, calendar: Calendar
    ) -> (value: Double, from: String)? {
        guard let end = calendar.date(byAdding: .month, value: 1, to: month), let value = number.before(end)
        else { return nil }
        return (value, month.formatted(.dateTime.month(.wide)))
    }

    /// The first of each month a gain may count from, the furthest back first: two months ago, then one.
    public static func months(before now: Date, calendar: Calendar = .current) -> [Date] {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        return [2, 1].compactMap { calendar.date(byAdding: .month, value: -$0, to: thisMonth) }
    }

    /// "since Sep 4" this year, "since Dec 22, 2025" before it.
    public static func sinceText(_ date: Date, now: Date = .now) -> String {
        String(localized: "since \(day(date, now: now))")
    }

    /// "Sep 4", or "Dec 22, 2025" before this year.
    public static func day(_ date: Date, now: Date) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let day = Date.FormatStyle.dateTime.month(.abbreviated).day()
        return date.formatted(thisYear ? day : day.year())
    }
}
