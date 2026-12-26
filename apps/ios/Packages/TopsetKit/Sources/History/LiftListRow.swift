import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One lift: its drawing and name over how far it has come, "↑ 22 lb since
/// October", and its figure on the right, the number to read down the list. At
/// the largest sizes the figure moves under the name.
struct LiftListRow: View {
    /// "332 lb" over "Est. max".
    struct Figure: Equatable {
        let value: String
        let caption: String
    }

    let stat: ExerciseStats
    let trend: LiftTrend?
    /// How far it has come; nil with one workout, or none lately, when the day it was last done says more.
    let gain: LiftGain?
    /// The list's trends have been read. Until then the line under the name only keeps its place.
    let isRead: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let large = typeSize.isAccessibilitySize
        let figure = Self.figure(stat, trend: trend)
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
        guard let gain else { return Text(verbatim: Self.day(stat.lastPerformedAt, now: .now)) }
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

    /// "127 lb" as "Est. max", "205 lb" as "Top set", "12" as "Most reps", "1:05" as "Longest hold", or "25 × 15" as "Best set".
    static func figure(_ stat: ExerciseStats, trend: LiftTrend?) -> Figure? {
        if let trend, let latest = trend.latest {
            if let best = trend.best {
                return Figure(value: best.text(latest, scale: trend.scale), caption: best.title)
            }
            return switch trend.climb {
            case nil: Figure(value: loadLabel(latest, whole: true), caption: String(localized: "Est. max"))
            case .topSet: Figure(value: loadLabel(latest, whole: true), caption: String(localized: "Top set"))
            case .reps: Figure(value: decimalText(latest), caption: String(localized: "Most reps"))
            }
        }
        if let best = stat.bestE1RMLb {
            return Figure(value: loadLabel(best, whole: true), caption: String(localized: "Est. max"))
        }
        return stat.bestSet.map { Figure(value: $0, caption: String(localized: "Best set")) }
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
