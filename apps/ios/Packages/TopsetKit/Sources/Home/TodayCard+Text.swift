import Contracts
import Foundation
import Store
import SwiftUI

/// The words on Today's card for each kind of day.
extension TodayCard {
    /// Get started and Block done explain themselves in a sentence; the rest give figures.
    var isSentence: Bool {
        switch today {
        case .noProgram, .ended: return true
        default: return false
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
        let ofWeeks = week.map { " · week \($0.now) of \($0.of)" } ?? ""
        switch today {
        case .noProgram: return String(localized: "Get started")
        case .ended: return String(localized: "Block done")
        case .startsLater(_, let date): return "Program starts \(date.formatted(.dateTime.weekday(.wide)))"
        case .today: return "Today\(ofWeeks)"
        case .done(_, let on, _):
            let when = Calendar.current.isDateInToday(on) ? "today" : on.formatted(.dateTime.weekday(.wide))
            return "Done \(when)\(ofWeeks)"
        case .rest: return "Rest day\(ofWeeks)"
        case .off(_, let change, _):
            if case .moved = change.kind { return "Moved\(ofWeeks)" }
            return "Rest day\(ofWeeks)"
        case .upNext: return "Up next\(ofWeeks)"
        case .weekDone(let count, _):
            return week.map { "Week \($0.now) done · \(count) of \(count)" } ?? "Week done · \(count) of \(count)"
        }
    }

    var title: String {
        switch today {
        case .noProgram: return String(localized: "What will you train?")
        case .ended(let name): return "\(name) is done"
        case .startsLater(let day, _), .today(let day, _): return day.name
        case .done(let name, _, _): return name
        case .rest(let next), .weekDone(_, let next):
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
        return note
    }

    var detail: String? {
        switch today {
        case .noProgram:
            return String(
                localized:
                    "Build a program, or just start lifting. Topset suggests next time’s weights from what you log.")
        case .ended:
            return String(
                localized: "Same days from Monday, with weights from what you logged.")
        case .startsLater(let day, _), .today(let day, _): return PlanText.summary(day)
        case .done(_, _, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        case .rest(let next), .weekDone(_, let next): return next.map { PlanText.summary($0.day) }
        case .upNext(let day, let place, let of): return "Day \(place) of \(of) · \(PlanText.summary(day))"
        case .off(_, _, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        }
    }
}
