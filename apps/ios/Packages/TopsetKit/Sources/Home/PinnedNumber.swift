import Contracts
import DesignSystem
import Foundation
import Training

/// A pinned chart as a row of Your progress: its one number, and the verdict
/// its full card gives. The card itself is behind See all.
struct PinnedNumber: Identifiable, Equatable {
    let id: String
    let mark: ProgressMark
    let title: String
    let detail: String
    var picture: ProgressPicture?
    /// What a tap opens; nil for Your progress, where its full card is.
    var route: HomeRoute?

    /// - Parameter scale: the lifter's Wilks scale; nil until they choose one.
    /// - Returns: nil for a chart Today already draws, as the week strip does the week and the calendar.
    static func of(_ widget: BuiltInWidget, in data: HomeData, scale: Wilks.Scale? = nil) -> PinnedNumber? {
        switch widget.type {
        case .strength, .week, .calendar: nil
        case .records: record(data) ?? empty(.records, String(localized: "Beat a past best to see it here"))
        case .volume: volume(data) ?? empty(.volume, String(localized: "Log a workout to see it here"))
        case .program: program(data) ?? empty(.program, String(localized: "Start a program to see it here"))
        case .consistency: days(data) ?? empty(.consistency, String(localized: "Log a workout to see it here"))
        case .recovery: sleep(data) ?? empty(.recovery, String(localized: "From Apple Health, every morning"))
        case .bodyweight: bodyweight(data) ?? empty(.bodyweight, String(localized: "Log a weigh-in to see it here"))
        case .goal:
            goal(data.goals.first { $0.id == widget.goalID?.rawValue } ?? data.goals.first)
                ?? empty(.goal, String(localized: "Set a target lift or body weight"))
        case .wilks: wilks(data, scale: scale) ?? empty(.wilks, String(localized: "See what your score needs"))
        }
    }

    /// A chart the lifter pinned before it has a number: its name, and what fills it in.
    private static func empty(_ type: WidgetType, _ detail: String) -> PinnedNumber {
        PinnedNumber(id: type.rawValue, mark: .symbol(type.systemImage), title: type.title, detail: detail)
    }

    private static func record(_ data: HomeData) -> PinnedNumber? {
        data.latestRecord.map { record in
            PinnedNumber(
                id: WidgetType.records.rawValue, mark: .lift(record.exerciseID), title: record.name,
                detail: String(localized: "New best \(record.setText) · \(record.dayText)"),
                route: .exercise(id: record.exerciseID))
        }
    }

    /// "Arms 6, aim for 16" for the muscle furthest behind; the card's own
    /// verdict in a deload, on a strength program, or once every muscle has enough.
    private static func volume(_ data: HomeData) -> PinnedNumber? {
        let verdict = VolumeWidget.verdict(
            data.volume, isDeload: data.isDeload, isLastWeek: data.volumeIsLastWeek, isStrength: data.isStrength)
        guard let verdict else { return nil }
        let behind = data.volumeBehindFirst.first { $0.sets < $0.target }
        let asks = !data.isDeload && !data.isStrength
        var title = verdict.words
        var picture: ProgressPicture?
        if asks, let behind {
            title = String(
                localized:
                    "\(behind.group) \(VolumeBar.whole(behind.sets)), aim for \(VolumeBar.whole(behind.target))")
            picture = .sets(done: Int(behind.sets), target: Int(behind.target))
        }
        return PinnedNumber(
            id: WidgetType.volume.rawValue, mark: .symbol(WidgetType.volume.systemImage), title: title,
            detail: data.volumeIsLastWeek ? String(localized: "Sets last week") : String(localized: "Sets this week"),
            picture: picture)
    }

    private static func program(_ data: HomeData) -> PinnedNumber? {
        data.program.map { program in
            let title =
                program.startsOn.map { String(localized: "Starts \($0.formatted(.dateTime.weekday(.wide)))") }
                ?? (program.isEasy
                    ? String(localized: "Easy week") : String(localized: "Week \(program.week) of \(program.weeks)"))
            return PinnedNumber(
                id: WidgetType.program.rawValue, mark: .symbol(WidgetType.program.systemImage), title: title,
                detail: program.name,
                picture: program.startsOn == nil
                    ? .meter(Double(program.week) / Double(max(program.weeks, 1))) : nil,
                route: .programs)
        }
    }

    /// "9 days trained in Dec" / "2 more than Nov".
    private static func days(_ data: HomeData) -> PinnedNumber? {
        guard let this = data.months.last else { return nil }
        let last = data.months.dropLast().last
        return PinnedNumber(
            id: WidgetType.consistency.rawValue, mark: .symbol(WidgetType.consistency.systemImage),
            title: this.trained == 1
                ? String(localized: "1 day trained in \(this.name)")
                : String(localized: "\(this.trained) days trained in \(this.name)"),
            detail: last.flatMap { MonthDays.comparison(this: this, last: $0) } ?? String(localized: "This month"),
            route: .calendar)
    }

    private static func sleep(_ data: HomeData) -> PinnedNumber? {
        data.lastNight?.sleep.map { sleep in
            PinnedNumber(
                id: WidgetType.recovery.rawValue, mark: .symbol(WidgetType.recovery.systemImage),
                title: String(localized: "Slept \(RecoveryWidget.hours(sleep.value))"), detail: sleep.note)
        }
    }

    private static func bodyweight(_ data: HomeData) -> PinnedNumber? {
        data.weighIns.last.map { latest in
            PinnedNumber(
                id: WidgetType.bodyweight.rawValue, mark: .symbol(WidgetType.bodyweight.systemImage),
                title: String(
                    localized: "Body weight \(BodyweightWidget.oneDecimal(latest)) \(WeightUnit.current.symbol)"),
                detail: BodyweightWidget.verdict(data.weighIns, since: data.weighInsSince)?.words
                    ?? String(localized: "Your last weigh-in"),
                picture: .line(data.weighIns, tint: Palette.dataBody), route: .body)
        }
    }

    private static func goal(_ goal: GoalProgress?) -> PinnedNumber? {
        goal.map { goal in
            PinnedNumber(
                id: "goal-\(goal.id)", mark: .symbol(WidgetType.goal.systemImage), title: GoalWidget.title(goal),
                detail: GoalWidget.verdict(goal).words,
                picture: goal.currentLb.map { .meter(goal.reached ? 1 : min(0.99, $0 / max(goal.targetLb, 1))) })
        }
    }

    private static func wilks(_ data: HomeData, scale: Wilks.Scale?) -> PinnedNumber? {
        guard case .success(let reading) = WilksReading.reading(data, scale: scale) else { return nil }
        return PinnedNumber(
            id: WidgetType.wilks.rawValue, mark: .symbol(WidgetType.wilks.systemImage),
            title: String(localized: "Wilks \(WilksWidget.whole(reading.score))"),
            detail: WilksWidget.verdict(reading)?.words ?? String(localized: "Your strength for your size"),
            picture: .line(reading.series.map(\.score), tint: Palette.accentText))
    }
}
