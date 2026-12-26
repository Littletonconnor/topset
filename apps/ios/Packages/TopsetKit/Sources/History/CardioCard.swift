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
            let words = RunningWords()
            let name = words.title(last.exerciseID)
            // One kind adds up in miles, several together only in time, as on the page it opens.
            let kinds = Set(outings.map { CardioGroup.of($0.exerciseID) })
            let measure = CardioMeasure(outings, kind: kinds.count == 1 ? kinds.first : nil)
            let monday = LocalDay.weekStart(today)
            let week = outings.filter { $0.localDate >= monday }.map(measure.amount).reduce(0, +)
            let length = measure.amount(last) > 0 ? ", \(measure.text(measure.amount(last)))" : ""
            let latest = String(localized: "\(name) \(day)") + length
            title = week > 0 ? String(localized: "\(measure.text(week)) this week") : latest
            detail = week > 0 ? latest : String(localized: "Your weeks, and every workout")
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
