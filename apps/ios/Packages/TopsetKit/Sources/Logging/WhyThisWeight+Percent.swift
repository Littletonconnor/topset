import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Why this weight for a lift the program writes as a percent of a max: the
/// weeks that max holds for, where this one sits, and what moves the max.
extension WhyThisWeight {
    /// What a percent lift reads.
    struct Percent: Hashable {
        var pct: Double
        var maxLb: Double
        /// The weight that percent makes.
        var plannedLb: Double
        /// What the max goes up to once every rep is made.
        var nextMaxLb: Double
        /// The program's week, and the weeks the max holds for; empty outside the program.
        var week = 0
        var weeks: [ProgramSpec.PercentWeek] = []
        /// The last set goes past its reps while there are some left.
        var pastReps = false
    }

    /// As many weeks as the picture has room to label.
    static let mostWeeks = 5

    static func percentStory(_ facts: Facts) -> Story? {
        guard let percent = facts.percent else { return nil }
        let words = percentWords(percent, today: facts.todayLb)
        let current = percent.weeks.first { $0.week == percent.week }
        let label = percentLabel(percent)
        var rows = [Story.Row(label: String(localized: "Today"), value: label)]
        if isRaised(percent, facts.todayLb) { rows = [.init(label: String(localized: "Your program"), value: label)] }
        if current?.isLighter != true {
            rows.append(
                .init(
                    label: String(localized: "Every rep made"),
                    value: String(localized: "Max goes up to \(loadLabel(percent.nextMaxLb))")))
        }
        return Story(
            picture: picture(percent, today: facts.todayLb), title: words.title, line: words.line, rows: rows,
            notes: blocks(facts))
    }

    /// "78% of your 355 lb max".
    private static func percentLabel(_ percent: Percent) -> String {
        String(localized: "\(decimalText(percent.pct))% of your \(loadLabel(percent.maxLb)) max")
    }

    /// Today's sets went over the plan, by the lifter's hand or because the first ones were easy.
    private static func isRaised(_ percent: Percent, _ today: Double?) -> Bool {
        today.map { $0 > percent.plannedLb + 0.5 } ?? false
    }

    /// The weeks as stacks, those after this one still to come; the lifter and the bar when there is one week or none.
    private static func picture(_ percent: Percent, today: Double?) -> Story.Picture {
        let weeks = shown(percent)
        guard weeks.count > 1 else { return .lift(loadLb: today ?? percent.plannedLb) }
        let stacks = weeks.map { week in
            PercentWeeks.Week(
                number: week.week, percent: "\(decimalText(week.pct))%", weight: loadText(week.loadLb),
                load: week.loadLb, isLighter: week.isLighter)
        }
        let ahead = weeks.indices.filter { weeks[$0].week > percent.week }.map { $0 + 1 }
        return .climb(stacks, ahead: Set(ahead))
    }

    /// The weeks around this one: the last behind it, then those ahead.
    static func shown(_ percent: Percent) -> [ProgramSpec.PercentWeek] {
        guard let now = percent.weeks.firstIndex(where: { $0.week == percent.week }) else { return [] }
        let first = max(0, min(now - 1, percent.weeks.count - mostWeeks))
        return Array(percent.weeks.dropFirst(first).prefix(mostWeeks))
    }

    /// Where this week sits in the climb, and what to do about it.
    private static func percentWords(_ percent: Percent, today: Double?) -> (title: String, line: String) {
        let load = loadLabel(percent.plannedLb)
        if let today, isRaised(percent, today) {
            return (
                String(localized: "\(loadLabel(today - percent.plannedLb)) over your program"),
                String(localized: "Your program has \(load) today. Every rep still counts toward a higher max.")
            )
        }
        let work = percent.weeks.filter { !$0.isLighter }
        guard let now = percent.weeks.first(where: { $0.week == percent.week }),
            let top = work.max(by: { ($0.loadLb, $0.week) < ($1.loadLb, $1.week) })
        else {
            return (
                String(localized: "\(load), from your max"),
                String(localized: "The weight goes up when your max does.")
            )
        }
        if now.isLighter {
            return (
                String(localized: "Easy week at \(load)"),
                String(localized: "A lighter week lets fatigue clear, so you come back stronger.")
            )
        }
        guard work.contains(where: { $0.loadLb < top.loadLb }) else {
            return (
                String(localized: "\(load) every week"),
                String(localized: "The weight holds through week \(top.week), so make every rep a clean one.")
            )
        }
        return climbing(percent, now: now, top: top, first: work.first)
    }

    private static func climbing(
        _ percent: Percent, now: ProgramSpec.PercentWeek, top: ProgramSpec.PercentWeek, first: ProgramSpec.PercentWeek?
    ) -> (title: String, line: String) {
        let load = loadLabel(now.loadLb)
        if now.loadLb == top.loadLb {
            return (
                String(localized: "\(load) is the heaviest week"),
                percent.pastReps
                    ? String(localized: "On the last set, do more reps if you can and stop with 1 left.")
                    : String(localized: "The weeks before built up to this. Rest fully between sets and get every rep.")
            )
        }
        if now.week > top.week {
            return (
                String(localized: "\(load), past the heaviest week"),
                String(localized: "Week \(top.week) was the heaviest. Lighter now, so keep every rep clean.")
            )
        }
        if now == first {
            return (
                String(localized: "\(load) starts the climb"),
                String(
                    localized:
                        "Light enough to make every rep, which leaves room to add weight through week \(top.week).")
            )
        }
        return (
            String(localized: "\(load), on the way to \(loadText(top.loadLb))"),
            String(localized: "Week \(top.week) is the heaviest. Make every rep here first.")
        )
    }
}
