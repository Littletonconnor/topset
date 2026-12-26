import Contracts
import Foundation
import Training

/// A max day in words: the page that sets it up, the weeks before it, the day and what came of it.
public enum MaxDayText {
    /// "Squat".
    public static func name(_ kind: MaxDay.Lift) -> String {
        switch kind {
        case .squat: String(localized: "Squat")
        case .bench: String(localized: "Bench")
        case .deadlift: String(localized: "Deadlift")
        }
    }

    /// "About 315 lb now", or what gives the lift a max.
    public static func now(_ pick: MaxDayPick) -> String {
        pick.maxLb.map { String(localized: "About \(loadLabel($0)) now") }
            ?? String(localized: "Do one hard set of 5 to add it")
    }

    /// "Six weeks to max day", "Four weeks to max day".
    public static func title(from first: Int) -> String {
        switch count(from: first) {
        case ...3: String(localized: "Three weeks to max day")
        case 4: String(localized: "Four weeks to max day")
        case 5: String(localized: "Five weeks to max day")
        default: String(localized: "Six weeks to max day")
        }
    }

    /// The weeks in a build-up that starts at `first` of the six.
    static func count(from first: Int) -> Int { MaxDay.weeks - first + 1 }

    /// "See the six weeks".
    public static func seeWeeks(from first: Int) -> String {
        switch count(from: first) {
        case ...3: String(localized: "See the three weeks")
        case 4: String(localized: "See the four weeks")
        case 5: String(localized: "See the five weeks")
        default: String(localized: "See the six weeks")
        }
    }

    /// "Start Monday", or "Start today".
    public static func start(on date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let days =
            calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date))
            .day ?? 0
        switch days {
        case ...0: return String(localized: "Start today")
        case ..<7: return String(localized: "Start \(date.formatted(.dateTime.weekday(.wide)))")
        default: return String(localized: "Start \(date.formatted(.dateTime.month(.wide).day()))")
        }
    }

    /// One stretch of the build-up: "Weeks 1 to 3: build", "Sets of 5, then 4, then 3".
    public struct Stretch: Hashable, Sendable, Identifiable {
        public let title: String
        public let detail: String
        public var id: String { title }
    }

    /// What the weeks do, numbered from 1 however late they start.
    public static func stretches(from first: Int, to day: Date) -> [Stretch] {
        let number = { (week: Int) in week - first + 1 }
        var all: [Stretch] = []
        if first <= 3 {
            let reps = (first...3).map { MaxDay.heavy(week: $0).reps }
            let detail =
                switch reps.count {
                case 1: String(localized: "Sets of \(reps[0])")
                case 2: String(localized: "Sets of \(reps[0]), then \(reps[1])")
                default: String(localized: "Sets of \(reps[0]), then \(reps[1]), then \(reps[2])")
                }
            all.append(
                Stretch(
                    title: first == 3
                        ? String(localized: "Week 1: build") : String(localized: "Weeks 1 to \(number(3)): build"),
                    detail: detail))
        }
        all.append(
            Stretch(
                title: String(localized: "Weeks \(number(4)) and \(number(5)): one heavy rep"),
                detail: String(localized: "Then a few lighter sets")))
        all.append(
            Stretch(
                title: String(localized: "Week \(number(MaxDay.weeks)): rest up"),
                detail: String(
                    localized: "Light sets, then lift fresh on \(day.formatted(.dateTime.weekday(.wide)))")))
        return all
    }

    /// "Your other lifts stay the same until week 5.", in the weeks as they are numbered.
    public static func others(from first: Int) -> String {
        String(localized: "Your other lifts stay the same until week \(5 - first + 1).")
    }

    /// "295 · 315 · 325".
    public static func attempts(_ lift: MaxDayRun.Lift) -> String {
        lift.attempts().loads.map { loadText($0) }.joined(separator: " · ")
    }

    /// "Week 3 of 6", as numbered in this build-up; "Starts January 4" before it.
    public static func progress(_ run: MaxDayRun, at date: Date = .now) -> String {
        guard let week = run.week(on: date) else {
            return String(localized: "Starts \(run.firstDate.formatted(.dateTime.month(.wide).day()))")
        }
        return String(localized: "Week \(week - run.firstWeek + 1) of \(count(from: run.firstWeek))")
    }

    /// "Max day is Saturday", "Max day is February 6".
    public static func whenIs(_ run: MaxDayRun, at date: Date = .now) -> String {
        run.daysOut(on: date) < 7
            ? String(localized: "Max day is \(run.date.formatted(.dateTime.weekday(.wide)))")
            : String(localized: "Max day is \(run.date.formatted(.dateTime.month(.wide).day()))")
    }

    /// "Set 1 sets your attempts": what the single is for, on the lift itself.
    public static var setsAttempts: String {
        String(localized: "Set 1 sets your attempts. Stop with 2 reps left.")
    }

    // MARK: Off track

    /// "Move max day to February 13?"
    public static func question(_ ask: MaxDayAsk) -> String {
        let later = ask.run.date.addingTimeInterval(7 * 86_400 + 43_200)
        return String(localized: "Move max day to \(later.formatted(.dateTime.month(.wide).day()))?")
    }

    /// "You missed a week of heavy sets", "Your squat is on hold, so it sits out".
    public static func why(_ ask: MaxDayAsk) -> String {
        guard let id = ask.hurtID else { return String(localized: "You missed a week of heavy sets") }
        return String(localized: "Your \(MaxText.short(id)) is on hold, so it sits out for now")
    }

    // MARK: After

    /// "You squatted 325", for the lift that beat its number by the most.
    public static func headline(_ run: MaxDayRun) -> String {
        guard let lead = lead(run), let best = lead.bestLb else {
            return String(localized: "Max day done")
        }
        switch lead.kind {
        case .squat: return String(localized: "You squatted \(loadText(best))")
        case .bench: return String(localized: "You benched \(loadText(best))")
        case .deadlift: return String(localized: "You deadlifted \(loadText(best))")
        }
    }

    /// The lift that beat its number by the most; nil with none made.
    public static func lead(_ run: MaxDayRun) -> MaxDayRun.Lift? {
        run.lifts.filter { $0.bestLb != nil }.max { over($0) < over($1) }
    }

    /// Pounds over what the lift was expected to do.
    static func over(_ lift: MaxDayRun.Lift) -> Double {
        (lift.bestLb ?? 0) - (lift.attempts().loads.last ?? lift.maxLb)
    }

    /// "10 lb more than expected", "As expected", or how it stands against six weeks ago.
    public static func verdict(_ lift: MaxDayRun.Lift) -> String? {
        guard let best = lift.bestLb else { return String(localized: "No attempt made today") }
        let over = over(lift)
        if over >= 1 { return String(localized: "\(loadLabel(over)) more than expected") }
        if over > -1 { return String(localized: "As expected") }
        let up = best - lift.maxLb
        return up >= 1 ? String(localized: "\(loadLabel(up)) up on six weeks ago") : nil
    }

    /// "Next week is easy. Upper Lower picks up again on February 15."
    public static func nextWeek(_ program: String?, after run: MaxDayRun) -> String {
        guard let program else { return String(localized: "Take an easy week, then pick a new program.") }
        let back = run.date.addingTimeInterval(8 * 86_400 + 43_200)
        return String(
            localized:
                "Next week is easy. \(program) picks up again on \(back.formatted(.dateTime.month(.wide).day())).")
    }
}

extension MaxDayRun {
    /// The program that goes on after the day; nil when the build-up was a program of its own.
    @MainActor
    public func programAfter(_ program: Program?) -> String? {
        guard let program, program.id != ownProgramID else { return nil }
        return program.name
    }

    /// Whether a workout holds the attempts.
    public static func holds(_ workoutID: String, defaults: UserDefaults = .standard) -> MaxDayRun? {
        read(defaults).flatMap { $0.workoutID == workoutID ? $0 : nil }
    }
}
