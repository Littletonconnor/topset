import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day of cardio in its week, or one piece of it on its day's page: when, how
/// long, a bar as long as the time in each family's colour, then what it was.
struct CardioListRow: View {
    /// "Mon" or "7:12 AM".
    private let when: String
    /// The same in full, for the largest text.
    private let whenInFull: String
    private let time: String
    private let detail: String
    /// Each family's time over the longest row's, in the order they stack.
    private let parts: [(family: CardioFamily, share: Double)]

    @Environment(\.dynamicTypeSize) private var typeSize

    /// A day's total.
    init(day: RunDay, longest: Double, words: RunningWords) {
        self.init(
            day.outings, when: day.date.formatted(.dateTime.weekday(.abbreviated)),
            whenInFull: day.date.formatted(.dateTime.weekday(.wide)), longest: longest, detail: words.pieces(day))
    }

    /// One piece of a day.
    init(run: RunSummary, longest: Double, words: RunningWords) {
        let when = run.startedAt.formatted(.dateTime.hour().minute())
        self.init([run], when: when, whenInFull: when, longest: longest, detail: words.piece(run))
    }

    private init(_ outings: [RunSummary], when: String, whenInFull: String, longest: Double, detail: String) {
        self.when = when
        self.whenInFull = whenInFull
        self.detail = detail
        time = lengthText(outings.compactMap(\.seconds).reduce(0, +))
        parts = CardioPage.stacking.compactMap { family in
            let seconds = outings.filter { $0.family == family }.compactMap(\.seconds).reduce(0, +)
            return seconds > 0 && longest > 0 ? (family: family, share: min(1, seconds / longest)) : nil
        }
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            if !typeSize.isAccessibilitySize {
                Text(verbatim: when).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    .lineLimit(1).fixedSize()
                    .frame(minWidth: 32, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: time).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                if !typeSize.isAccessibilitySize { bar }
                Text(verbatim: typeSize.isAccessibilitySize ? "\(whenInFull) · \(detail)" : detail)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var bar: some View {
        GeometryReader { proxy in
            HStack(spacing: 2) {
                ForEach(parts, id: \.family) { part in
                    RoundedRectangle(cornerRadius: 3).fill(part.family.color)
                        .frame(width: max(4, proxy.size.width * part.share - 2))
                }
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
