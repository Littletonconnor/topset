import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Weeks of cardio as bars of time that stack rides, runs, walks and the rest,
/// with round hours beside them and each month's name under its first week.
struct CardioWeekBars: View {
    /// Oldest first, empty ones too.
    let weeks: [CardioWeek]
    /// Hands back a tapped week's Monday. Nil where a week leads nowhere.
    var onTap: ((String) -> Void)?

    private static let plot: CGFloat = 132

    private var longest: Double { weeks.map(\.seconds).max() ?? 0 }

    var body: some View {
        let axis = CardioTimeAxis(longest: longest)
        return HStack(alignment: .top, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(weeks) { week in
                        if let onTap {
                            Button {
                                onTap(week.monday)
                            } label: {
                                bar(week, axis: axis)
                            }
                            .buttonStyle(.plain)
                        } else {
                            bar(week, axis: axis)
                        }
                    }
                }
                .frame(height: Self.plot)
                .background(alignment: .bottom) { lines(axis) }
                months
            }
            labels(axis)
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Cardio time each week"))
        .accessibilityChartDescriptor(audio)
    }

    /// One week, its families stacked with a sliver of the card between them.
    private func bar(_ week: CardioWeek, axis: CardioTimeAxis) -> some View {
        VStack(spacing: 2) {
            ForEach(CardioPage.stacking.reversed(), id: \.self) { family in
                let height = Self.plot * week.seconds(family) / axis.top
                if height > 0 {
                    RoundedRectangle(cornerRadius: 3).fill(family.color).frame(height: max(2, height - 2))
                }
            }
        }
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .contentShape(.rect)
    }

    private func lines(_ axis: CardioTimeAxis) -> some View {
        ZStack(alignment: .bottom) {
            ForEach([0] + axis.lines, id: \.self) { line in
                Rectangle().fill(Palette.separator).frame(height: 0.5).offset(y: -Self.plot * line / axis.top)
            }
        }
    }

    private func labels(_ axis: CardioTimeAxis) -> some View {
        ZStack(alignment: .bottomLeading) {
            ForEach(axis.lines, id: \.self) { line in
                Text(verbatim: lengthText(line)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize()
                    // No height of its own, so its middle sits on the line.
                    .frame(height: 0)
                    .offset(y: -Self.plot * line / axis.top)
            }
        }
        .frame(height: Self.plot, alignment: .bottomLeading)
    }

    /// Each month's name under its first whole week.
    private var months: some View {
        let names = Self.months(weeks.map(\.monday))
        return HStack(spacing: 0) {
            ForEach(weeks.indices, id: \.self) { index in
                Text(verbatim: names.first { $0.week == index }?.name ?? "")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// Each month's name under its first whole week on a chart. The last
    /// week never starts one, because its name would run off the edge.
    static func months(_ mondays: [String]) -> [(week: Int, name: String)] {
        let starts = mondays.map { LocalDate.date(from: $0) }
        return zip(starts, starts.dropFirst()).enumerated().compactMap { index, pair in
            guard let before = pair.0, let start = pair.1, index + 2 < mondays.count,
                !Calendar.current.isDate(before, equalTo: start, toGranularity: .month)
            else { return nil }
            return (week: index + 1, name: start.formatted(.dateTime.month(.abbreviated)))
        }
    }

    private var audio: ChartAudio {
        ChartAudio(
            title: String(localized: "Cardio time each week"), measure: String(localized: "Time"),
            points: weeks.map {
                ChartAudio.Point(date: LocalDate.date(from: $0.monday) ?? .now, value: $0.seconds)
            }, continuous: false, spoken: { lengthText($0) })
    }
}
