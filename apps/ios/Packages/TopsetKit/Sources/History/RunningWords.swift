import Foundation
import Store
import Training

/// The words for cardio in History.
nonisolated struct RunningWords {
    var unit = RunUnit(.current)

    init(unit: RunUnit = RunUnit(.current)) { self.unit = unit }

    /// "Outdoor run", "Spin class", "Hike"; the catalog's own name for one the Cardio sheet doesn't list.
    func title(_ exerciseID: String) -> String {
        if let activity = CardioActivity(rawValue: exerciseID) { return activity.title }
        if RunExercises.isWalk(exerciseID) { return CardioActivity.treadmillWalk.title }
        if RunExercises.isRun(exerciseID) { return CardioActivity.treadmillRun.title }
        return Catalog.exercise(exerciseID)?.name ?? String(localized: "Cardio")
    }

    /// "Mon, Dec 21", with its year before this one.
    func date(_ date: Date, now: Date = .now) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        return date.formatted(thisYear ? style : style.year())
    }

    /// "Today", "Yesterday", "Monday", then "Sat, Dec 19".
    func day(_ day: String, now: Date) -> String {
        let date = LocalDate.date(from: day) ?? now
        return switch LocalDay.daysBetween(day, LocalDate.string(for: now)) {
        case ...0: String(localized: "Today")
        case 1: String(localized: "Yesterday")
        case 2...6: date.formatted(.dateTime.weekday(.wide))
        default: self.date(date, now: now)
        }
    }

    /// "Dec 21", with its year before this one.
    func dayOfYear(_ date: Date, now: Date) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        return date.formatted(thisYear ? style : style.year())
    }

    /// What a day was: "Outdoor run", "2 walks", or "Spin class and 3 mi run".
    func what(_ day: RunDay) -> String {
        if let run = day.only { return title(run.exerciseID) }
        let kinds = Set(day.outings.map { CardioGroup.of($0.exerciseID) })
        if kinds.count == 1, let kind = kinds.first { return kind.noun.count(day.outings.count) }
        return day.outings.reversed().map { run in
            guard run.isOnFoot else { return title(run.exerciseID) }
            let distance = DistanceUnit.long.text(run.metres)
            return run.isWalk ? String(localized: "\(distance) walk") : String(localized: "\(distance) run")
        }.formatted(.list(type: .and))
    }

    /// "18:35 /mi".
    func pace(_ seconds: Double) -> String { "\(timeText(seconds)) /\(unit.rawValue)" }

    var paceTitle: String { unit == .mi ? String(localized: "Mile time") : String(localized: "Km time") }
}
