import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The big number at the top of Body and of a measurement's screen: the
/// 7-day average (or the latest, for a measure logged now and then), its
/// 4-week change in words, and when the last entry was. It sits in the same
/// card as the chart, with the list's own insets, so nothing reaches the
/// card's rounded corners. Its words are grey: the number is the one loud
/// thing, and colour stays on the chart's line.
struct BodyHero: View {
    let kind: MetricKind
    let trend: BodyTrend
    /// The line under the number, built once here rather than on every render.
    private let context: String

    /// - Parameter lastLogged: when the newest entry was taken.
    init(kind: MetricKind, trend: BodyTrend, lastLogged: Date) {
        self.kind = kind
        self.trend = trend
        context = Self.context(kind, change: trend.change4w, lastLogged: lastLogged)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(kind == .bodyweightLb ? "7-day average" : "Latest")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: BodyText.number(kind, shownValue))
                    .numberStyle(.xl)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: BodyText.symbol(kind))
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink2)
            }
            Text(verbatim: context)
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Weight reads its average; a measurement its latest entry.
    private var shownValue: Double { kind == .bodyweightLb ? trend.average7d : trend.latest.value }

    /// "Down 1.6 lb in 4 weeks · Logged today", or "Last logged Dec 6" before
    /// there are 4 weeks to compare.
    static func context(_ kind: MetricKind, change: Double?, lastLogged: Date, now: Date = .now) -> String {
        let when =
            Calendar.current.isDate(lastLogged, inSameDayAs: now)
            ? String(localized: "Logged today")
            : String(localized: "Last logged \(lastLogged.formatted(.dateTime.month(.abbreviated).day()))")
        guard let change else { return when }
        return "\(BodyText.change(kind, change)) · \(when)"
    }
}
