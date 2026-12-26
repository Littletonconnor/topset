import Foundation
import Store
import Training

/// A day of cardio in a list, or one piece of it on its day's page: when, what
/// it was, and how far or how long with a second figure under it.
nonisolated struct CardioEntry: Hashable, Sendable, Identifiable {
    let day: RunDay
    /// "Mon, Dec 21" or "7:12 AM".
    let when: String
    /// "Outdoor run · 37:05", "2 walks · 55:15" or "Stationary bike".
    let detail: String
    /// "4 mi" or "40 min"; nil when nothing measured it.
    let value: String?
    /// "9:16 /mi", "13.4 mph", or how far beside its time.
    let under: String?

    var id: String { day.id }

    /// - Parameter inTime: on a page that adds up in time.
    init(_ day: RunDay, inTime: Bool, unit: RunUnit, now: Date) {
        self.init(day, when: RunningWords(unit: unit).date(day.date, now: now), inTime: inTime, unit: unit)
    }

    /// One piece on its day's page.
    init(piece run: RunSummary, inTime: Bool, unit: RunUnit) {
        self.init(
            RunDay(id: run.id, outings: [run]),
            when: run.isTimeAssumed ? "" : run.startedAt.formatted(.dateTime.hour().minute()), inTime: inTime,
            unit: unit)
    }

    private init(_ day: RunDay, when: String, inTime: Bool, unit: RunUnit) {
        self.day = day
        self.when = when
        let words = RunningWords(unit: unit)
        let outings = day.outings
        let metres = outings.map(\.metres).reduce(0, +)
        let far = outings.first { $0.metres > 0 }.map { $0.scale.text(metres) }
        let time = day.time > 0 ? lengthText(day.time) : nil
        // Miles of a ride and of a walk don't add up, nor does a rower's 500 m time with a ride's speed.
        let isOneKind = Set(outings.map { CardioGroup.of($0.exerciseID) }).count == 1
        guard !inTime, let far else {
            detail = words.what(day)
            value = time ?? far
            under = isOneKind && time != nil ? far : nil
            return
        }
        // The exact time where nothing else on the row says it.
        detail = [words.what(day), day.seconds.map(timeText)].compactMap { $0 }.joined(separator: " · ")
        value = far
        let rate = outings.first.map { CardioRate.of($0.exerciseID) }
        under = rate.flatMap { rate in
            isOneKind
                ? rate.value(metres: metres, seconds: day.seconds, unit: unit).map { rate.textAlone($0, unit: unit) }
                : nil
        }
    }
}
