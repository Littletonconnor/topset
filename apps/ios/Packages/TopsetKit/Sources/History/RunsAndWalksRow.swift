import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The way into Runs and walks at the top of History: how far this week, the
/// last one, and the last 12 weeks as small bars with this week in blue.
struct RunsAndWalksRow: View {
    /// What the row says, worked out once per load off the main actor.
    nonisolated struct Figures: Equatable, Sendable {
        let title: String
        let detail: String
        /// Each week's share of the biggest one, oldest first.
        let bars: [Double]

        @concurrent
        static func of(_ outings: [RunSummary], now: Date) async -> Figures? { Figures(outings, now: now) }

        init?(_ outings: [RunSummary], now: Date, calendar: Calendar = .current) {
            guard let last = outings.max(by: { $0.startedAt < $1.startedAt }) else { return nil }
            let scale = DistanceUnit.long
            let weeks = RunWeek.last(
                RunsAndWalksPage.chartWeeks, of: outings.map(\.outing),
                through: LocalDate.string(for: now, calendar: calendar))
            let day = RunsAndWalksRow.day(last.startedAt, now: now, calendar: calendar)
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
            let most = weeks.map(\.metres).max() ?? 0
            bars = weeks.map { most > 0 ? $0.metres / most : 0 }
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
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: "figure.run")
                .font(.topsetTitle2).foregroundStyle(Palette.dataRun)
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: figures?.title ?? " ").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: figures?.detail ?? " ").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .monospacedDigit()
            Spacer(minLength: Space.s2)
            if let figures, !typeSize.isAccessibilitySize { bars(figures.bars) }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .cardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows your runs and walks")
    }

    private func bars(_ shares: [Double]) -> some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(Array(shares.enumerated()), id: \.offset) { index, share in
                Capsule()
                    .fill(index == shares.count - 1 ? Palette.dataRun : Palette.fillControlStrong)
                    .frame(width: 4, height: max(3, 28 * share))
            }
        }
        .frame(height: 28, alignment: .bottom)
        .accessibilityHidden(true)
    }
}
