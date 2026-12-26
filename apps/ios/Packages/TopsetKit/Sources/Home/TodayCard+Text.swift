import Contracts
import Foundation
import Store
import SwiftUI

/// The words on Today's card for each kind of day.
extension TodayCard {
    /// Get started and Block done explain themselves in a sentence; the rest give figures.
    var isSentence: Bool {
        switch today {
        case .noProgram, .back, .ended: return true
        default: return easyLine != nil
        }
    }

    /// See program sits on the eyebrow line when the day has no planned workout to start.
    var showsProgramLink: Bool {
        switch today {
        case .rest, .off, .done, .startsLater, .weekDone: return true
        default: return false
        }
    }

    var eyebrow: Text { Text(eyebrowText) }

    var eyebrowText: String {
        let ofWeeks =
            isEasyWeek ? String(localized: " · easy week") : week.map { " · week \($0.now) of \($0.of)" } ?? ""
        switch today {
        case .noProgram: return String(localized: "Get started")
        case .again(let next) where next.isBack: return "\(Self.welcome)\n\(length(next.day))"
        case .again(let next): return "\(Self.lastDone(next.last)) · \(length(next.day))"
        // On two lines: the sky beside the lifter has no room for both on one.
        case .back(let layoff, let day):
            guard layoff.isFirst else { return "\(Self.welcome)\n\(length(day))" }
            return "Week \(layoff.week) of \(layoff.weeks) · \(length(day))"
        case .ended: return String(localized: "Program done")
        case .startsLater(let day, let date):
            return "Program starts \(date.formatted(.dateTime.weekday(.wide))) · \(length(day))"
        case .today(let day, _):
            // The page is already titled Today, so the card leads with the week and how long it takes.
            if isEasyWeek { return String(localized: "Easy week · \(length(day))") }
            return (week.map { "Week \($0.now) of \($0.of) · " } ?? "") + length(day)
        case .done(_, _, let next?), .weekDone(_, let next?):
            // What was lifted today is in History: the card is about the workout to come.
            return "Next: \(next.date.formatted(.dateTime.weekday(.wide))) · \(length(next.day))"
        case .done(_, let on, _):
            let when = Calendar.current.isDateInToday(on) ? "today" : on.formatted(.dateTime.weekday(.wide))
            return "Done \(when)\(ofWeeks)"
        case .rest: return "Rest day\(ofWeeks)"
        case .off(_, let change, _):
            if case .moved = change.kind { return "Moved\(ofWeeks)" }
            return "Rest day\(ofWeeks)"
        case .upNext(let day, _, _): return "Up next\(ofWeeks) · \(length(day))"
        case .weekDone(let count, _):
            if isEasyWeek { return String(localized: "Easy week done · \(count) of \(count)") }
            return week.map { "Week \($0.now) done · \(count) of \(count)" } ?? "Week done · \(count) of \(count)"
        }
    }

    var title: String {
        switch today {
        case .noProgram: return String(localized: "What will you train?")
        case .again(let next): return next.isNamed ? next.day.name : String(localized: "Your last workout")
        case .ended(let name): return "\(name) is done"
        case .startsLater(let day, _), .today(let day, _), .back(_, let day): return day.name
        case .done(_, _, let next?), .weekDone(_, let next?): return next.day.name
        case .done(let name, _, _): return name
        case .weekDone: return String(localized: "Rest")
        case .rest(let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" } ?? "Rest"
        case .upNext(let day, _, _): return day.name
        case .off(let day, let change, _):
            if case .moved(let date) = change.kind {
                return "\(day.name) on \(date.formatted(.dateTime.weekday(.wide)))"
            }
            return "\(day.name) rests today"
        }
    }

    /// The change line under the title: today's own, or why the day is off.
    var shownNote: String? {
        if case .off(_, let change, _) = today { return change.reasonLine }
        let lines = [deloadNote, note].compactMap { $0 }
        return lines.isEmpty ? nil : lines.joined(separator: " ")
    }

    /// "Deload week: 10% lighter, 1 set fewer. Stop at RPE 6." when the listed workout is in one.
    private var deloadNote: String? {
        guard today.lineupDay != nil, let planned = opening?.planned else { return nil }
        return WorkoutLog.deloadReason(planned)
    }

    var detail: String? {
        if let easyLine { return easyLine }
        switch today {
        case .noProgram:
            return String(
                localized:
                    "Find a program that fits you, or just start lifting. Topset suggests next time’s weights from what you log."
            )
        case .back(let layoff, _):
            if layoff.isFirst { return nil }
            return layoff.isLighter
                ? String(localized: "Every set, a little lighter.")
                : String(localized: "Every set, at the weights you left.")
        case .ended:
            return String(
                localized: "Same days from Monday, with weights from what you logged.")
        // A day with its lifts listed under it needs no count of them.
        case .again, .startsLater, .today, .done, .weekDone: return nil
        case .rest(let next): return next.map { "\(PlanText.contents(opening?.day ?? $0.day)) · \(length($0.day))" }
        case .upNext(_, let place, let of): return "Day \(place) of \(of)"
        case .off(let day, _, let next):
            // A moved day's title already says when it runs.
            guard next?.day.dayKey != day.dayKey else { return nil }
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        }
    }

    /// "Last done Friday", "Last done Dec 4".
    static func lastDone(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: now).day ?? 0
        switch days {
        case ...0: return String(localized: "Done today")
        case 1: return String(localized: "Last done yesterday")
        case ..<7: return "Last done \(date.formatted(.dateTime.weekday(.wide)))"
        default: return "Last done \(date.formatted(.dateTime.month(.abbreviated).day()))"
        }
    }

    /// "~55 min": how long a day with its lifts listed takes, warm-up included, or the time it was cut to.
    private func length(_ day: ProgramDay) -> String {
        "~\(short?.minutes ?? ShortWorkout.wholeMinutes(opening?.day ?? day)) min"
    }
}
