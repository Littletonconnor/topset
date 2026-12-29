import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One lift: its drawing and name over how far it has come, "↑ 22 lb since
/// October", and its figure on the right, the number its own page leads with.
struct LiftListRow: View {
    /// "225 lb", and what it is where that isn't plain: "Est. max".
    struct Figure: Equatable {
        let value: String
        let caption: String?
    }

    let stat: ExerciseStats
    /// Nil for a lift not done in the list's window.
    let standing: Standing?
    /// The list's lifts have been read. Until then the line under the name only keeps its place.
    let isRead: Bool

    var body: some View {
        let figure = isRead ? Self.figure(stat, number: standing?.number) : nil
        let gain = standing?.gain
        LiftGainRow(
            stat.exerciseID, name: stat.name, gained: gain?.gained,
            // Until the lifts are read, the line only keeps its place.
            detail: isRead ? gain?.words ?? Self.day(stat.lastPerformedAt, now: .now) : " ",
            now: figure?.value, caption: figure?.caption)
    }

    /// "225 lb", "12 reps" or "1:05": what the lift's page leads with. A lift left alone longer than the list looks
    /// back has its best set, "225 × 8".
    static func figure(_ stat: ExerciseStats, number: LiftNumber?) -> Figure? {
        if let number, let now = number.now {
            let measure = number.measure
            // "20 lb" of help or on a belt isn't the lift's weight, so those say which.
            return Figure(
                value: measure.text(now), caption: [.help, .added].contains(measure) ? measure.title : nil)
        }
        if let set = stat.bestSet { return Figure(value: set, caption: String(localized: "Best set")) }
        return stat.bestE1RMLb.map {
            Figure(value: loadLabel($0, whole: true), caption: String(localized: "Est. max"))
        }
    }

    /// "Today", "Yesterday", the weekday within the last week ("Fri"), else
    /// the date ("Nov 28", with the year once it isn't this one).
    nonisolated static func day(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let start = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        switch days {
        case ...0: return String(localized: "Today")
        case 1: return String(localized: "Yesterday")
        case 2...6: return date.formatted(.dateTime.weekday(.abbreviated))
        default:
            let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
            return sameYear
                ? date.formatted(.dateTime.month(.abbreviated).day())
                : date.formatted(.dateTime.month(.abbreviated).day().year())
        }
    }
}

extension LiftListRow {
    /// Where a lift is and how far it has come, worked out once for the list.
    nonisolated struct Standing: Equatable, Sendable {
        let number: LiftNumber
        /// Nil with one workout, or none lately, when the day it was last done says more.
        let gain: LiftGain?

        /// Every lift's, off the main actor.
        @concurrent
        static func all(_ trends: [String: LiftTrend], now: Date) async -> [String: Standing] {
            trends.mapValues { trend in
                let isBodyweight = Catalog.exercise(trend.exerciseID)?.loadingType == .bodyweight
                let number = LiftNumber(trend.history, bodyweight: isBodyweight)
                return Standing(number: number, gain: LiftGain(number, now: now))
            }
        }
    }
}
