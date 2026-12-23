import Foundation
import Store
import Training

/// The words for runs and walks in History.
nonisolated struct RunningWords {
    var unit = RunUnit(.current)
    private var scale: DistanceUnit { .long }

    init(unit: RunUnit = RunUnit(.current)) { self.unit = unit }

    func filter(_ kind: RunKind) -> String {
        switch kind {
        case .all: String(localized: "All")
        case .runs: String(localized: "Runs")
        case .walks: String(localized: "Walks")
        }
    }

    /// "Outdoor run", "Treadmill walk", "Hike".
    func title(_ exerciseID: String) -> String {
        switch exerciseID {
        case RunExercises.outdoor: String(localized: "Outdoor run")
        case RunExercises.walk: String(localized: "Outdoor walk")
        case RunExercises.hike: String(localized: "Hike")
        default:
            RunExercises.isWalk(exerciseID)
                ? String(localized: "Treadmill walk") : String(localized: "Treadmill run")
        }
    }

    /// "3 runs, 2 walks · 2 h 34 min", with only what the week holds.
    func week(_ week: RunWeek) -> String {
        let text = counts(runs: week.runs, walks: week.walks)
        return week.seconds >= 60 ? "\(text) · \(length(week.seconds))" : text
    }

    /// "2 walks · 25:08 · 22:26 /mi", "1 run, 1 walk · 48:10", or the only
    /// one's own line. A run and a walk share no mile time.
    func day(_ day: RunDay) -> String {
        if let run = day.only { return detail(exerciseID: run.exerciseID, seconds: day.seconds, pace: day.pace) }
        return line(counts(runs: day.runs, walks: day.walks), seconds: day.seconds, pace: day.pace)
    }

    /// "3 runs, 2 walks", with only what there is.
    private func counts(runs: Int, walks: Int) -> String {
        var counts: [String] = []
        if runs > 0 { counts.append(count(runs, walks: false)) }
        if walks > 0 { counts.append(count(walks, walks: true)) }
        return counts.joined(separator: ", ")
    }

    /// "1 run", "3 walks".
    func count(_ number: Int, walks: Bool) -> String {
        switch (walks, number == 1) {
        case (false, true): String(localized: "1 run")
        case (false, false): String(localized: "\(number) runs")
        case (true, true): String(localized: "1 walk")
        case (true, false): String(localized: "\(number) walks")
        }
    }

    /// "49 min", "2 h 34 min", "3 h".
    func length(_ seconds: Double) -> String {
        let minutes = Int((seconds / 60).rounded())
        let (hours, rest) = (minutes / 60, minutes % 60)
        if hours == 0 { return String(localized: "\(minutes) min") }
        return rest == 0 ? String(localized: "\(hours) h") : String(localized: "\(hours) h \(rest) min")
    }

    /// "Outdoor run · 49:47 · 9:13 /mi", leaving out a time that was not logged.
    func detail(exerciseID: String, seconds: Double?, pace: Double?) -> String {
        line(title(exerciseID), seconds: seconds, pace: pace)
    }

    private func line(_ what: String, seconds: Double?, pace: Double?) -> String {
        var parts = [what]
        if let seconds { parts.append(timeText(seconds)) }
        if let pace { parts.append("\(timeText(pace)) /\(unit.rawValue)") }
        return parts.joined(separator: " · ")
    }

    var paceTitle: String { unit == .mi ? String(localized: "Mile time") : String(localized: "Km time") }

    func chartLabel(walks: Bool) -> String {
        switch (walks, unit == .mi) {
        case (false, true): String(localized: "Mile time, each run")
        case (false, false): String(localized: "Km time, each run")
        case (true, true): String(localized: "Mile time, each walk")
        case (true, false): String(localized: "Km time, each walk")
        }
    }

    /// "1", or "0.42 mi" for a shorter last split.
    func splitLabel(_ index: Int, _ split: RunSplit) -> String {
        RunSplitBar.isWhole(split, unit: unit) ? "\(index + 1)" : scale.text(split.metres)
    }
}
