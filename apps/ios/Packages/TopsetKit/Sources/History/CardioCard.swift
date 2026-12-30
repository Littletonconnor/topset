import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The way into Cardio under History's sky: the last one's drawing with this week beside it, how far for a lifter who
/// only runs and walks, how long once they do anything else.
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
        HStack(spacing: Space.s3) {
            ExerciseIcon(figures?.exerciseID ?? RunExercises.outdoor, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: figures?.title ?? " ").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: figures?.detail ?? " ").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .monospacedDigit()
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .cardSurface()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(figures))
        .accessibilityHint("Shows your cardio")
    }

    /// The row's name until its figures load, so VoiceOver never lands on a button with no words.
    nonisolated static func spoken(_ figures: Figures?) -> String {
        figures.map { "\($0.title), \($0.detail)" } ?? String(localized: "Cardio")
    }
}
