import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The big number at the top of Body and of a measurement's screen: the
/// 7-day average (or the latest, for a measure logged now and then), its
/// 4-week change in words, and when the last entry was. It sits in the same
/// card as the chart, with the list's own insets, so nothing reaches the
/// card's rounded corners.
struct BodyHero: View {
    let kind: MetricKind
    let trend: BodyTrend
    let loggedToday: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: kind == .bodyweightLb ? "Weight · 7-day average" : "\(BodyText.title(kind)) · latest")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.dataBody)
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

    private var context: String {
        let change = trend.change4w.map { BodyText.change(kind, $0) }
        let when = loggedToday ? "logged today" : nil
        let parts = [change, when].compactMap { $0 }
        return parts.isEmpty
            ? "The 4-week change shows once there are 4 weeks of entries" : parts.joined(separator: " · ")
    }
}
