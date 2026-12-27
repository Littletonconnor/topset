import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One lift: its drawing and name over how far it has come, "↑ 22 lb since
/// October", and its figure on the right, the number its own page leads with. At
/// the largest sizes the figure moves under the name.
struct LiftListRow: View {
    /// "225 lb" over "Weight".
    struct Figure: Equatable {
        let value: String
        let caption: String
    }

    let stat: ExerciseStats
    /// Nil for a lift not done in the list's window.
    let standing: Standing?
    /// The list's lifts have been read. Until then the line under the name only keeps its place.
    let isRead: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let large = typeSize.isAccessibilitySize
        let figure = isRead ? Self.figure(stat, number: standing?.number) : nil
        HStack(spacing: Space.s3) {
            ExerciseIcon(stat.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: stat.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(large ? 3 : 2)
                if large, let figure { figureText(figure, alignment: .leading) }
                progress.font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if !large, let figure { figureText(figure, alignment: .trailing).fixedSize() }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    /// "↑ 22 lb since October" with the gain in green, "Same since October", or the day it was last done.
    private var progress: Text {
        guard isRead else { return Text(verbatim: " ") }
        guard let gain = standing?.gain else { return Text(verbatim: Self.day(stat.lastPerformedAt, now: .now)) }
        guard let gained = gain.gained else { return Text(verbatim: gain.words) }
        let size = Text("\(Image(systemName: "arrow.up")) \(gained)")
            .fontWeight(.semibold).foregroundStyle(Palette.statusUp)
        return Text("\(size) \(Text(verbatim: gain.words))")
    }

    private func figureText(_ figure: Figure, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: figure.value).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
            Text(verbatim: figure.caption).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    /// "225 lb" as "Weight", "12" as "Most reps", "1:05" as "Longest hold": what the lift's page leads with. A lift
    /// left alone longer than the list looks back has its best, "225 × 8" as "Best set".
    static func figure(_ stat: ExerciseStats, number: LiftNumber?) -> Figure? {
        if let number, let now = number.now {
            let measure = number.measure
            // The caption says reps already.
            let value = measure == .reps ? measure.number(now) : LiftDots.text(now, measure)
            return Figure(value: value, caption: measure.title)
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
