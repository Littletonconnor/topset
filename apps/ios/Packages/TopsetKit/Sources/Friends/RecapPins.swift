import DesignSystem
import Foundation
import Store

/// A month's weeks or a year's months as loading pins: a plate for each day trained, gold for one with a new best.
enum RecapPins {
    static func pins(_ recap: TrainingRecap) -> [PlatePins.Pin] {
        recap.parts.enumerated().map { index, part in
            let (label, name) = names(part.start, of: recap.period, isFirst: index == 0)
            var spoken = [name, part.days == 0 ? String(localized: "no workouts") : RecapText.days(part.days)]
            if part.best > 0 { spoken.append(String(localized: "\(part.best) with a new best")) }
            return PlatePins.Pin(
                id: name, label: label, done: part.days, best: part.best, spoken: spoken.joined(separator: ", "))
        }
    }

    /// What a plate is.
    static func note(_ recap: TrainingRecap) -> String {
        recap.parts.contains { $0.best > 0 }
            ? String(localized: "A plate for each day. Gold had a new best.")
            : String(localized: "A plate for each day.")
    }

    /// "Nov 2" and then "9" for weeks, "N" for a month, with what VoiceOver says.
    private static func names(_ start: Date, of period: RecapPeriod, isFirst: Bool) -> (label: String, name: String) {
        switch period {
        case .month:
            let day = start.formatted(.dateTime.month(.abbreviated).day())
            return (isFirst ? day : start.formatted(.dateTime.day()), String(localized: "Week of \(day)"))
        case .year: return (start.formatted(.dateTime.month(.narrow)), RecapText.monthName(start))
        }
    }
}
