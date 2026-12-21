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

    private var same: Verdict {
        Verdict(text: String(localized: "No change"), symbol: nil, better: false)
    }

    /// A small figure under the time and distance.
    struct Figure: Identifiable, Equatable {
        var label: String
        var value: String
        var unit: String?
        var isHeart = false
        var id: String { label }
    }

    /// Mile time and speed, then heart rate, steps and climb when there are any.
    func figures(metres: Double, seconds: Double, steps: Int?, detail: RunDetailRecord?) -> [Figure] {
        var out: [Figure] = []
        if let pace = RunRecords.pace(metres: metres, seconds: seconds, unit: unit), pace > 0 {
            out.append(Figure(label: changeLabel(.pace), value: timeText(pace)))
            out.append(
                Figure(
                    label: String(localized: "Avg speed"), value: String(format: "%.1f", 3600 / pace), unit: speedUnit))
        }
        if let bpm = detail?.avgBpm {
            out.append(Figure(label: changeLabel(.heartRate), value: "\(bpm)", unit: "bpm", isHeart: true))
        }
        if let steps, steps > 0 {
            out.append(Figure(label: String(localized: "Steps"), value: steps.formatted()))
        }
        if let climb = detail?.elevationGainM {
            out.append(Figure(label: String(localized: "Climb"), value: self.climb(climb)))
        }
        return out
    }

    /// One thing worth naming: a record, or the longest in a while.
    struct Highlight: Identifiable, Equatable {
        var title: String
        var detail: String?
        var isRecord: Bool
        var id: String { title }
    }

    /// Up to three records, or the longest in a while when it set none.
    func highlights(_ review: RunReview) -> [Highlight] {
        guard review.bests.isEmpty else {
            return review.bests.prefix(3).map {
                let words = best($0)
                return Highlight(title: words.title, detail: words.detail, isRecord: true)
            }
        }
        return review.longestSince.map { [Highlight(title: longestSince($0), detail: nil, isRecord: false)] } ?? []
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

    func climb(_ metres: Double) -> String {
        mile ? "\(Int((metres / 0.3048).rounded())) ft" : "\(Int(metres.rounded())) m"
    }

    /// "1", or "0.42 mi" for a shorter last split.
    func splitLabel(_ index: Int, _ split: RunDetailRecord.Split) -> String {
        split.meters < unit.metres * 0.99 ? scale.text(split.meters) : "\(index + 1)"
    }
}
