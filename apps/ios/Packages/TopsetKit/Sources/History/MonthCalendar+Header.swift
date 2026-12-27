import DesignSystem
import SwiftUI

/// The month card's header and count.
extension MonthCalendar {
    // MARK: Header

    var header: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Space.s2))
        return layout {
            title
                .font(.topsetTitle2)
                .maxLines(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            HStack(spacing: 0) {
                if monthsAway != 0 {
                    Button(action: { onMove(monthsAway) }, label: { Text("Today") })
                        .font(.topsetBody.weight(.semibold))
                        .frame(minHeight: HitTarget.min)
                        .padding(.trailing, Space.s2)
                }
                Button(action: { onMove(-1) }, label: { arrow("Previous month", systemImage: "chevron.left") })
                    .disabled(!hasEarlier)
                Button(action: { onMove(1) }, label: { arrow("Next month", systemImage: "chevron.right") })
                    .disabled(!hasLater)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .fontWeight(.semibold)
            .tint(Palette.accentText)
        }
    }

    /// "December 2026": the month bold, the year quieter.
    var title: Text {
        let month = Text(grid.interval.start, format: .dateTime.month(.wide)).foregroundStyle(Palette.ink)
        let year = Text(grid.interval.start, format: .dateTime.year()).fontWeight(.regular)
            .foregroundStyle(Palette.ink2)
        return Text("\(month) \(year)")
    }

    /// A month arrow, a full touch target around the small chevron. The
    /// borderless style tints it and greys it out at the last month either way.
    func arrow(_ title: LocalizedStringKey, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
            .contentShape(.rect)
    }

    /// "9 days  this month · 2 this week": the one big number on the tab.
    func count(_ summary: MonthSummary) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                figure(summary)
                detail(summary)
            }
            VStack(alignment: .leading, spacing: 2) {
                figure(summary)
                detail(summary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: summary.spoken))
        .contentTransition(.numericText())
    }

    func figure(_ summary: MonthSummary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: summary.count).numberStyle(.lg).foregroundStyle(Palette.ink)
            Text(verbatim: summary.unit).font(.topsetHeadline).foregroundStyle(Palette.ink)
        }
    }

    func detail(_ summary: MonthSummary) -> some View {
        Text(verbatim: summary.detail).font(.topsetBody).foregroundStyle(Palette.ink2).maxLines(1)
    }
}
