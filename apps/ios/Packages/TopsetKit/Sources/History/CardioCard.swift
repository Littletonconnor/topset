import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The way into Cardio at the top of History: the lifter doing the last one in
/// its scene, with this week over the sky: how far for a lifter who only runs
/// and walks, how long once they do anything else.
struct CardioCard: View {
    /// What the row says, worked out once per load off the main actor.
    nonisolated struct Figures: Equatable, Sendable {
        let title: String
        let detail: String
        /// The last one's exercise, for the picture.
        let exerciseID: String

        @concurrent
        static func of(_ outings: [RunSummary], now: Date) async -> Figures? { Figures(outings, now: now) }

        init?(_ outings: [RunSummary], now: Date, calendar: Calendar = .current) {
            guard let last = outings.max(by: { $0.startedAt < $1.startedAt }) else { return nil }
            exerciseID = last.exerciseID
            let day = CardioCard.day(last.startedAt, now: now, calendar: calendar)
            let today = LocalDate.string(for: now, calendar: calendar)
            guard outings.allSatisfy(\.isOnFoot) else {
                let words = RunningWords()
                let length = last.seconds.map { ", \(lengthText($0))" } ?? ""
                let latest = String(localized: "\(words.title(last.exerciseID)) \(day)") + length
                let week = CardioWeek.last(1, of: outings.compactMap(\.piece), through: today).last?.seconds ?? 0
                title = week >= 60 ? String(localized: "\(lengthText(week)) this week") : latest
                detail = week >= 60 ? latest : String(localized: "Your time each week, and every session")
                return
            }
            let scale = DistanceUnit.long
            let weeks = RunWeek.last(
                RunsAndWalksPage.chartWeeks, of: outings.map(\.outing),
                through: today)
            let distance = scale.text(last.metres)
            let latest =
                last.isWalk
                ? String(localized: "Last walk \(day), \(distance)")
                : String(localized: "Last run \(day), \(distance)")
            let week = weeks.last?.metres ?? 0
            title = week > 0 ? String(localized: "\(scale.text(week)) this week") : latest
            let offers =
                scale.symbol() == .miles
                ? String(localized: "Distance, mile times and splits")
                : String(localized: "Distance, km times and splits")
            detail = week > 0 ? latest : offers
        }
    }

    /// "today" and "yesterday" mid-sentence, else the day a lift's row shows.
    nonisolated private static func day(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today") }
        let before = calendar.date(byAdding: .day, value: -1, to: now) ?? now
        if calendar.isDate(date, inSameDayAs: before) { return String(localized: "yesterday") }
        return LiftListRow.day(date, now: now, calendar: calendar)
    }

    /// Nil until they load: the row keeps its place and height.
    let figures: Figures?

    var body: some View {
        SceneCard(
            figures?.exerciseID ?? RunExercises.outdoor, title: Text(verbatim: figures?.title ?? " "),
            detail: Text(verbatim: figures?.detail ?? " "), size: .strip
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows your cardio")
    }
}
