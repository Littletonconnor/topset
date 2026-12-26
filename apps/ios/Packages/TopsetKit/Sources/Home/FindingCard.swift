import Contracts
import DesignSystem
import Foundation
import SwiftUI

/// One AI finding as a card of Your progress: who wrote it and when, the
/// sentence with Topset's numbers in indigo, and the finding's own picture
/// under it. Everything else is one tap away, on the finding's own screen.
struct FindingCard: View {
    let record: InsightRecord
    let now: Date

    /// What stands under the sentence.
    enum Picture: Equatable {
        /// A muscle's sets, a plate each, against the fewest it needs.
        case sets(muscle: String, done: Int, target: Int)
        case dots([Double])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            FindingByline(author: record.author, date: record.updatedAt, now: now)
            Text(InsightHeadline.text(record.headline, figures: record.figures, tint: Palette.dataSleep))
                .font(.topsetTitle3)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            picture
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .contentShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var picture: some View {
        switch Self.picture(record) {
        case .sets(let muscle, let done, let target):
            SideBySide {
                Text(verbatim: muscle).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
            } trailing: {
                HStack(spacing: Space.s3) {
                    SetSleeve(done: done, target: target).frame(width: 132, height: 24)
                    Text("\(done) of \(target)").font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .padding(.top, Space.s1)
        case .dots(let values):
            RisingDots(values, ink: Palette.ink2, leading: Space.s2, trailing: Space.s3, below: 10)
                .frame(height: RisingDots.height)
        case nil: EmptyView()
        }
    }

    /// Counts that stack as plates, one pin per period, on the finding's screen.
    static let counted: Set<String> = ["hard_sets", "sessions", "records"]

    /// A muscle's sets against its target, dots for a lift or a measurement with a line, and nothing otherwise.
    static func picture(_ record: InsightRecord) -> Picture? {
        for figure in record.figures {
            if let sets = sets(figure) { return sets }
            if !counted.contains(figure.metric), figure.series.count > 1 { return .dots(figure.series.map(\.value)) }
        }
        return nil
    }

    /// "Hard sets · Hamstrings" with "Target 10–20" is hamstrings against 10. Half sets still short count as none.
    private static func sets(_ figure: InsightFigureRecord) -> Picture? {
        guard figure.metric == "hard_sets", let value = figure.value,
            let muscle = figure.label.components(separatedBy: " · ").dropFirst().last,
            let target = figure.detail?.split(whereSeparator: { !$0.isNumber }).first.flatMap({ Int($0) }), target > 0
        else { return nil }
        return .sets(muscle: muscle, done: Int(value), target: target)
    }
}

/// "✦ Claude · today": who wrote a finding and when, under its sentence.
struct FindingByline: View {
    let author: String
    let date: Date
    let now: Date

    var body: some View {
        HStack(spacing: Space.s1) {
            Image(systemName: "sparkles").foregroundStyle(Palette.dataSleep).accessibilityHidden(true)
            Text(verbatim: "\(author) · \(Self.when(date, now: now))")
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .maxLines(1)
    }

    /// "today", "yesterday", a weekday within the week, then "Dec 14".
    static func when(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let days =
            calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now))
            .day ?? 0
        switch days {
        case ...0: return String(localized: "today")
        case 1: return String(localized: "yesterday")
        case 2...6: return date.formatted(.dateTime.weekday(.wide))
        default: return date.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}
