import Foundation
import Store
import Training

/// The words for cardio in History.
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

    /// "Outdoor run", "Spin class", "Hike"; the catalog's own name for one the Cardio sheet doesn't list.
    func title(_ exerciseID: String) -> String {
        if let activity = CardioActivity(rawValue: exerciseID) { return activity.title }
        if RunExercises.isWalk(exerciseID) { return CardioActivity.treadmillWalk.title }
        if RunExercises.isRun(exerciseID) { return CardioActivity.treadmillRun.title }
        return Catalog.exercise(exerciseID)?.name ?? String(localized: "Cardio")
    }

    /// "Rides", for a chart's legend.
    func family(_ family: CardioFamily) -> String {
        switch family {
        case .ride: String(localized: "Rides")
        case .run: String(localized: "Runs")
        case .walk: String(localized: "Walks")
        case .other: String(localized: "Other")
        }
    }

    /// "2 rides, 1 run, 1 walk", or "3 sessions" of only machines, classes or swims.
    func week(_ week: CardioWeek) -> String {
        let others = week.count(.other)
        var counts: [String] = []
        switch week.count(.ride) {
        case 0: break
        case 1: counts.append(String(localized: "1 ride"))
        case let rides: counts.append(String(localized: "\(rides) rides"))
        }
        let onFoot = self.counts(runs: week.count(.run), walks: week.count(.walk))
        if !onFoot.isEmpty { counts.append(onFoot) }
        if others > 0 {
            if counts.isEmpty {
                return others == 1 ? String(localized: "1 session") : String(localized: "\(others) sessions")
            }
            counts.append(String(localized: "\(others) other"))
        }
        return counts.joined(separator: ", ")
    }

    /// What a day's time was: "Spin class, from Apple Watch", "Outdoor walk, 2.1 mi", or "Spin class and 3.0 mi run".
    func pieces(_ day: RunDay) -> String {
        if let only = day.only { return piece(only) }
        return day.outings.reversed().map { run in
            guard run.isOnFoot else { return title(run.exerciseID) }
            let distance = scale.text(run.metres)
            return run.isWalk ? String(localized: "\(distance) walk") : String(localized: "\(distance) run")
        }.formatted(.list(type: .and))
    }

    /// One piece's name with its distance, or else the app it came from.
    func piece(_ run: RunSummary) -> String {
        let name = title(run.exerciseID)
        if run.metres > 0 { return "\(name), \(run.scale.text(run.metres))" }
        return run.source.map { String(localized: "\(name), from \($0)") } ?? name
    }

    /// "3 runs, 2 walks · 2 h 34 min", with only what the week holds.
    func week(_ week: RunWeek) -> String {
        let text = counts(runs: week.runs, walks: week.walks)
        return week.seconds >= 60 ? "\(text) · \(lengthText(week.seconds))" : text
    }

    /// "34 runs, 11 walks", or "45 sessions" once there is anything else.
    func total(_ outings: [RunSummary]) -> String {
        guard outings.allSatisfy(\.isOnFoot) else {
            return outings.count == 1 ? String(localized: "1 session") : String(localized: "\(outings.count) sessions")
        }
        let walks = outings.count(where: \.isWalk)
        return counts(runs: outings.count - walks, walks: walks)
    }

    /// "4.3" and "mi", for a figure whose unit is set smaller.
    func distance(_ metres: Double) -> (value: String, unit: String) {
        (scale.value(ofMetres: metres).formatted(), scale.symbol().rawValue)
    }

    /// What this week is measured against: last week's distance, or, in the
    /// first week with any, how long it took.
    func besideThisWeek(_ weeks: [RunWeek]) -> String {
        let before = weeks.dropLast()
        guard let week = weeks.last, week.metres > 0, before.allSatisfy({ $0.metres <= 0 }) else {
            return String(localized: "Last week \(scale.text(before.last?.metres ?? 0))")
        }
        return week.seconds >= 60 ? lengthText(week.seconds) : counts(week)
    }

    /// "Mon, Dec 21", with its year before this one.
    func date(_ date: Date, now: Date = .now) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        return date.formatted(thisYear ? style : style.year())
    }

    /// "2 walks · 25:08", or the only one's name and time.
    func what(_ day: RunDay) -> String {
        if let run = day.only { return detail(exerciseID: run.exerciseID, seconds: day.seconds, pace: nil) }
        return line(counts(runs: day.runs, walks: day.walks), seconds: day.seconds, pace: nil)
    }

    /// "18:35 /mi".
    func pace(_ seconds: Double) -> String { "\(timeText(seconds)) /\(unit.rawValue)" }

    /// "2 walks · 25:08 · 22:26 /mi", "1 run, 1 walk · 48:10", or the only
    /// one's own line. A run and a walk share no mile time.
    func day(_ day: RunDay) -> String {
        if let run = day.only { return detail(exerciseID: run.exerciseID, seconds: day.seconds, pace: day.pace) }
        return line(counts(runs: day.runs, walks: day.walks), seconds: day.seconds, pace: day.pace)
    }

    /// "3 runs, 2 walks", with only what there is.
    func counts(_ week: RunWeek?) -> String { counts(runs: week?.runs ?? 0, walks: week?.walks ?? 0) }

    /// "3 runs, 2 walks", with only what there is.
    func counts(runs: Int, walks: Int) -> String {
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

    /// "Outdoor run · 49:47 · 9:13 /mi", leaving out a time that was not logged.
    func detail(exerciseID: String, seconds: Double?, pace: Double?) -> String {
        line(title(exerciseID), seconds: seconds, pace: pace)
    }

    private func line(_ what: String, seconds: Double?, pace: Double?) -> String {
        var parts = [what]
        if let seconds { parts.append(timeText(seconds)) }
        if let pace { parts.append(self.pace(pace)) }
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
