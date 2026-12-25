import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// The finished run's, class's or other cardio's words: titles, records and how it compares, in miles
/// for a lifter on pounds and km on kilograms.
struct RunSummaryWords {
    let exerciseID: String
    let unit: RunUnit
    private let scale = DistanceUnit.long

    var walking: Bool { RunExercises.isWalk(exerciseID) }
    var mile: Bool { unit == .mi }

    var title: String { CardioActivity(rawValue: exerciseID)?.title ?? Catalog.exercise(exerciseID)?.name ?? "" }

    var againstUsual: String {
        switch CardioActivity(rawValue: exerciseID) {
        case .outdoorWalk, .treadmillWalk: String(localized: "Against your last walks")
        case .hike: String(localized: "Against your last hikes")
        case .outdoorRide, .spinClass, .stationaryBike, .airBike: String(localized: "Against your last rides")
        case .rower: String(localized: "Against your last rows")
        case .poolSwim: String(localized: "Against your last swims")
        case .outdoorRun, .treadmillRun: String(localized: "Against your last runs")
        default: String(localized: "Against your last few")
        }
    }

    /// "Your longest run since October", with its year once that October is nearly a year back.
    func longestSince(_ localDate: String, now: Date = .now) -> String {
        let number = Int(localDate.split(separator: "-").dropFirst().first ?? "") ?? 1
        let names = Calendar.current.standaloneMonthSymbols
        let name = names.indices.contains(number - 1) ? names[number - 1] : localDate
        let isLongAgo = LocalDay.daysBetween(localDate, LocalDate.string(for: now)) > 330
        let month = isLongAgo ? "\(name) \(localDate.prefix(4))" : name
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

    /// How one figure compares: the words, and an arrow the way the number
    /// moved. Even with the usual has no arrow and is never better or worse.
    struct Verdict: Equatable {
        var text: String
        var symbol: String?
        var better: Bool
    }

    /// "14 s faster", "0.5 mi shorter", "4 bpm lower", "No change".
    func verdict(_ change: RunReview.Change) -> Verdict {
        let size = abs(change.change)
        let better = change.better
        let text: String
        switch change.kind {
        case .pace:
            guard size >= 1 else { return same }
            let amount = size < 60 ? "\(Int(size)) s" : timeText(size)
            text = better ? String(localized: "\(amount) faster") : String(localized: "\(amount) slower")
        case .distance:
            guard scale.value(ofMetres: size) >= 0.05 else { return same }
            let amount = scale.text(size)
            text = better ? String(localized: "\(amount) further") : String(localized: "\(amount) shorter")
        case .heartRate:
            guard size >= 1 else { return same }
            text =
                better ? String(localized: "\(Int(size)) bpm lower") : String(localized: "\(Int(size)) bpm higher")
        }
        // A lower heart rate is better, so its arrow points the other way.
        let rose = change.kind == .heartRate ? !better : better
        return Verdict(text: text, symbol: rose ? "arrow.up" : "arrow.down", better: better)
    }

    /// One line of the comparison: what it is, and how it went.
    struct Row: Equatable {
        var label: String
        var verdict: Verdict
    }

    func row(_ change: RunReview.Change) -> Row { Row(label: changeLabel(change.kind), verdict: verdict(change)) }

    /// A rower's or a ski erg's 500 m time and distance, or a ride's distance alone.
    func rows(_ review: CardioReview) -> [Row] {
        let scale = RunFigure.scale(of: exerciseID)
        var rows: [Row] = []
        if scale == .metres, let split = review.split {
            let amount = abs(split) < 60 ? "\(Int(abs(split))) s" : timeText(abs(split))
            let text = split > 0 ? String(localized: "\(amount) faster") : String(localized: "\(amount) slower")
            rows.append(
                Row(
                    label: String(localized: "500 m time"),
                    verdict: abs(split) < 1
                        ? same : Verdict(text: text, symbol: split > 0 ? "arrow.up" : "arrow.down", better: split > 0)))
        }
        if let metres = review.distance {
            let amount = scale.text(abs(metres))
            let text = metres > 0 ? String(localized: "\(amount) further") : String(localized: "\(amount) shorter")
            rows.append(
                Row(
                    label: String(localized: "Distance"),
                    verdict: scale.value(ofMetres: abs(metres)) < (scale == .long ? 0.05 : 1)
                        ? same
                        : Verdict(text: text, symbol: metres > 0 ? "arrow.up" : "arrow.down", better: metres > 0)))
        }
        return rows
    }

    private var same: Verdict {
        Verdict(text: String(localized: "No change"), symbol: nil, better: false)
    }

    /// Up to three records, or the longest in a while when it set none.
    func highlights(_ review: RunReview) -> [HighlightRows.Row] {
        guard review.bests.isEmpty else {
            return review.bests.prefix(3).map {
                let words = best($0)
                return HighlightRows.Row(title: words.title, detail: words.detail, isRecord: true)
            }
        }
        return review.longestSince.map { [HighlightRows.Row(title: longestSince($0), detail: nil, isRecord: false)] }
            ?? []
    }

    /// A record's title and detail.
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

    /// "1", or "0.42 mi" for a shorter last split.
    func splitLabel(_ index: Int, _ split: RunDetailRecord.Split) -> String {
        split.meters < unit.metres * 0.99 ? scale.text(split.meters) : "\(index + 1)"
    }
}
