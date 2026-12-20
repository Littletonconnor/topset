import Contracts
import Foundation
import Training

/// The finished run's words: titles, records and how it compares, in miles
/// for a lifter on pounds and km on kilograms.
struct RunSummaryWords {
    let exerciseID: String
    let unit: RunUnit
    private let scale = DistanceUnit.long

    var walking: Bool { RunExercises.isWalk(exerciseID) }
    var mile: Bool { unit == .mi }
    var unitText: String { mile ? "mi" : "km" }
    var paceUnit: String { mile ? "/mi" : "/km" }
    var speedUnit: String { mile ? "mph" : "km/h" }

    var title: String {
        let treadmill = exerciseID != RunExercises.outdoor && exerciseID != RunExercises.walk
        switch (walking, treadmill) {
        case (false, false): return String(localized: "Outdoor run")
        case (false, true): return String(localized: "Treadmill run")
        case (true, false): return String(localized: "Outdoor walk")
        case (true, true): return String(localized: "Treadmill walk")
        }
    }

    var againstUsual: LocalizedStringResource {
        walking ? "Against your last walks" : "Against your last runs"
    }

    /// "Your longest run since October".
    func longestSince(_ localDate: String) -> String {
        let number = Int(localDate.split(separator: "-").dropFirst().first ?? "") ?? 1
        let names = Calendar.current.standaloneMonthSymbols
        let month = names.indices.contains(number - 1) ? names[number - 1] : localDate
        return walking
            ? String(localized: "Your longest walk since \(month)")
            : String(localized: "Your longest run since \(month)")
    }

    func changeLabel(_ kind: RunReview.Change.Kind) -> String {
        switch kind {
        case .pace: mile ? String(localized: "Mile time") : String(localized: "Km time")
        case .distance: String(localized: "Distance")
        case .heartRate: String(localized: "Avg heart rate")
        }
    }

    /// "14 s faster", "0.5 mi shorter", "4 bpm lower".
    func changeText(_ change: RunReview.Change) -> String {
        let size = abs(change.change)
        switch change.kind {
        case .pace:
            if size < 1 { return String(localized: "Even with your usual") }
            let amount = size < 60 ? "\(Int(size)) s" : timeText(size)
            return change.better ? String(localized: "\(amount) faster") : String(localized: "\(amount) slower")
        case .distance:
            let amount = scale.text(size)
            if scale.value(ofMetres: size) < 0.05 { return String(localized: "Even with your usual") }
            return change.better ? String(localized: "\(amount) further") : String(localized: "\(amount) shorter")
        case .heartRate:
            if size < 1 { return String(localized: "Even with your usual") }
            return change.better
                ? String(localized: "\(Int(size)) bpm lower") : String(localized: "\(Int(size)) bpm higher")
        }
    }

    /// The band's title and detail for a record.
    func best(_ best: RunReview.Best) -> (title: String, detail: String) {
        switch best {
        case .fastestSplit(let seconds, let by):
            return (
                mile ? String(localized: "Fastest mile yet") : String(localized: "Fastest km yet"), beat(seconds, by)
            )
        case .effort(let key, let seconds, let by):
            return (String(localized: "\(key.title) yet"), beat(seconds, by))
        case .longest(let metres):
            return (
                walking ? String(localized: "Longest walk yet") : String(localized: "Longest run yet"),
                scale.text(metres)
            )
        case .mostWeek(let metres):
            return (
                mile ? String(localized: "Most miles in a week") : String(localized: "Most km in a week"),
                String(localized: "\(scale.text(metres)) this week")
            )
        }
    }

    /// "8:12, 9 s under your best".
    private func beat(_ seconds: Double, _ by: Double?) -> String {
        guard let by, by >= 1 else { return timeText(seconds) }
        let amount = by < 60 ? "\(Int(by)) s" : timeText(by)
        return String(localized: "\(timeText(seconds)), \(amount) under your best")
    }

    func climb(_ metres: Double) -> String {
        mile ? "\(Int((metres / 0.3048).rounded())) ft" : "\(Int(metres.rounded())) m"
    }

    /// "1", or "0.42 mi" for a shorter last split.
    func splitLabel(_ index: Int, _ split: RunDetailRecord.Split) -> String {
        split.meters < unit.metres * 0.99 ? scale.text(split.meters) : "\(index + 1)"
    }
}
