import Contracts
import Foundation
import Training

/// A week in words, the same on Today, on its own page, on the program and in
/// its notification.
public enum WeekText {
    /// "How week 3 went", "What's next?" in the program's last week, or "How your week went" with no program.
    public static func title(_ week: WeeklyCheckIn) -> String {
        if week.asksWhatsNext { return String(localized: "What’s next?") }
        return week.hasProgram
            ? String(localized: "How week \(week.week) went") : String(localized: "How your week went")
    }

    /// The page's name: "Week 3 of 6", or "Dec 14 to 20" with no program.
    public static func span(_ week: WeeklyCheckIn) -> String {
        guard !week.hasProgram else { return String(localized: "Week \(week.week) of \(week.weeks)") }
        let calendar = Calendar.iso
        let from = week.firstDay.formatted(.dateTime.month(.abbreviated).day())
        let isOneMonth =
            calendar.component(.month, from: week.firstDay) == calendar.component(.month, from: week.lastDay)
        let to = week.lastDay.formatted(isOneMonth ? .dateTime.day() : .dateTime.month(.abbreviated).day())
        return String(localized: "\(from) to \(to)")
    }

    /// "4 of 4 workouts", the whole program's in its last week, or "2 workouts, 1 run" with no program.
    public static func workouts(_ week: WeeklyCheckIn) -> String {
        if let total = week.total { return String(localized: "\(total.done) of \(total.planned) workouts") }
        guard !week.hasProgram else { return String(localized: "\(week.daysDone) of \(week.daysPlanned) workouts") }
        let lifted =
            week.daysDone == 1 ? String(localized: "1 workout") : String(localized: "\(week.daysDone) workouts")
        switch week.runs {
        case 0: return lifted
        case 1: return String(localized: "\(lifted), 1 run")
        default: return String(localized: "\(lifted), \(week.runs) runs")
        }
    }

    /// The one thing the week came to: "2 lifts went up", "Back Squat is stuck", "3 of 4 goals hit".
    public static func headline(_ week: WeeklyCheckIn) -> String {
        if week.asksWhatsNext { return lastWeek(week) }
        if let stuck = stuckLift(week), week.gains.count <= 1 {
            return String(localized: "\(Catalog.name(stuck)) is stuck")
        }
        if !week.gains.isEmpty { return wentUp(week.gains.count) }
        if let advice = week.advice { return CoachText.title(advice.answer) }
        if !week.hasProgram { return String(localized: "Your week") }
        if week.isLighter { return String(localized: "A lighter week, done") }
        return week.daysPlanned > 0 && week.daysDone >= week.daysPlanned
            ? String(localized: "Every workout done") : String(localized: "Week \(week.week) is over")
    }

    private static func lastWeek(_ week: WeeklyCheckIn) -> String {
        let goals = week.results.compactMap(\.goal)
        let hit = goals.count { $0.status == .reached }
        if hit > 0 { return String(localized: "\(hit) of \(goals.count) goals hit") }
        let up = week.results.count(where: \.isUp)
        return up > 0 ? wentUp(up) : String(localized: "Your last week")
    }

    private static func wentUp(_ count: Int) -> String {
        count == 1 ? String(localized: "1 lift went up") : String(localized: "\(count) lifts went up")
    }

    /// The lift the week's fix is about, once it has stopped climbing.
    static func stuckLift(_ week: WeeklyCheckIn) -> String? {
        week.advice.flatMap { $0.answer.set == nil ? nil : $0.answer.exerciseId }
    }

    /// The lift that pictures the week: the stuck one it is about, one that went up, or one it has a goal for.
    public static func lift(_ week: WeeklyCheckIn) -> String {
        if !week.asksWhatsNext, week.gains.count <= 1, let stuck = stuckLift(week) { return stuck }
        return week.gains.first?.exerciseID ?? week.results.first?.exerciseID ?? week.goals.first?.exerciseID
            ?? "deadlift"
    }

    /// The notification's line: "3 of 4 workouts, and Back Squat went up".
    static func news(_ week: WeeklyCheckIn) -> String {
        let done = week.total == nil ? workouts(week) : String(localized: "Your program is ending")
        switch week.gains.count {
        case 0: return String(localized: "\(done). See what to do next week.")
        case 1: return String(localized: "\(done), and \(week.gains[0].name) went up")
        default: return String(localized: "\(done), and \(week.gains.count) lifts went up")
        }
    }
}
