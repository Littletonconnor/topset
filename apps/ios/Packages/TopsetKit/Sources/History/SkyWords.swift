import Foundation
import Training

/// What the sky over a lift's page says: the weight now and how it moved, or
/// the touched workout's weight, day and reps.
nonisolated struct SkyWords: Equatable, Sendable {
    /// "215", or an en dash while the range has no workouts.
    let number: String
    /// "lb", "reps", "hold", or "kg added" where the number alone could be the whole weight.
    let unit: String?
    let change: LiftDots.Change
    /// The arrow points down: less help is a gain.
    let goesDown: Bool

    init(_ lift: LiftDots, touched dot: LiftDots.Dot? = nil, now: Date = .now) {
        let measure = lift.measure
        let value = dot?.value ?? lift.now
        number =
            if measure == .gain, let shown = dot ?? lift.mark {
                // One workout is the first; a latest one level with it reads as the same, never "0%".
                dot == nil && lift.line.count > 1 && lift.now == 0
                    ? String(localized: "Same") : lift.gainText(shown)
            } else {
                value.map(measure.number) ?? "\u{2013}"
            }
        unit = value.flatMap { Self.unit(measure, $0) }
        goesDown = measure.lessIsBetter
        if let dot {
            change = .note(Self.day(dot, now: now))
        } else if measure == .gain, lift.line.count > 1, case .note(let since) = lift.change {
            change = .note(String(localized: "Strength \(since)"))
        } else {
            change = lift.change
        }
    }

    private static func unit(_ measure: LiftDots.Measure, _ value: Double) -> String? {
        let unit = measure.unit(value)
        return switch measure {
        case .added: unit.map { String(localized: "\($0) added") }
        case .help: unit.map { String(localized: "\($0) help") }
        case .hold: String(localized: "hold")
        case .weight, .reps, .gain, .far: unit
        }
    }

    /// "Mon, Apr 20 · 8, 8, 8 reps", with the year when it isn't this one.
    static func day(_ dot: LiftDots.Dot, now: Date = .now) -> String {
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        let isThisYear = Calendar.current.isDate(dot.date, equalTo: now, toGranularity: .year)
        let day = dot.date.formatted(isThisYear ? style : style.year())
        let sets = dot.reps ?? dot.sets
        return sets.isEmpty ? day : "\(day) · \(sets)"
    }
}
