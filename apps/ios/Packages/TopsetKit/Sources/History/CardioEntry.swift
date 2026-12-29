import Foundation
import Store
import Training

/// A day of cardio in a list, or one piece of it on its day's page: what it
/// was over when, and how far or how long over a second figure.
nonisolated struct CardioEntry: Hashable, Sendable, Identifiable {
    let day: RunDay
    /// The last one's, for the picture.
    let exerciseID: String
    /// "Outdoor run" or "2 walks".
    let title: String
    /// "Yesterday" or "7:12 AM"; empty for a time nobody logged.
    let when: String
    /// "4 mi" or "40 min"; nil when nothing measured it.
    let value: String?
    /// "9:16 /mi", "13.4 mph", how far beside its time, or a class's "146 bpm".
    let under: String?
    /// True for a day with a new best.
    var isBest = false

    var id: String { day.id }

    /// - Parameters:
    ///   - bests: the ids of all that set a new best.
    ///   - inTime: on a page that adds up in time.
    init(_ day: RunDay, bests: Set<RunSummary.ID> = [], inTime: Bool, unit: RunUnit, now: Date) {
        self.init(day, when: RunningWords(unit: unit).day(day.id, now: now), inTime: inTime, unit: unit)
        isBest = day.outings.contains { bests.contains($0.id) }
    }

    /// One piece on its day's page.
    init(piece run: RunSummary, inTime: Bool, unit: RunUnit) {
        self.init(
            RunDay(id: run.id, outings: [run]),
            when: run.isTimeAssumed ? "" : run.startedAt.formatted(.dateTime.hour().minute()), inTime: inTime,
            unit: unit)
    }

    private init(_ day: RunDay, when: String, inTime: Bool, unit: RunUnit) {
        let outings = day.outings
        self.day = day
        self.when = when
        title = RunningWords(unit: unit).what(day)
        exerciseID = outings.first?.exerciseID ?? RunExercises.outdoor
        let metres = outings.map(\.metres).reduce(0, +)
        let far = outings.first { $0.metres > 0 }.map { $0.scale.text(metres) }
        let time = day.time > 0 ? lengthText(day.time) : nil
        let beats = day.only?.avgBpm.map { String(localized: "\($0) bpm") }
        // Miles of a ride and of a walk don't add up, nor does a rower's 500 m time with a ride's speed.
        let isOneKind = Set(outings.map { CardioGroup.of($0.exerciseID) }).count == 1
        guard !inTime, let far else {
            value = time ?? far
            under = (isOneKind && time != nil ? far : nil) ?? (value == nil ? nil : beats)
            return
        }
        value = far
        let rate = outings.first.map { CardioRate.of($0.exerciseID) }
        under = rate.flatMap { rate in
            isOneKind
                ? rate.value(metres: metres, seconds: day.seconds, unit: unit).map { rate.textAlone($0, unit: unit) }
                : nil
        }
    }
}
