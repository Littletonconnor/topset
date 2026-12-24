import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// This week's time as the one big number, over the last 12 weeks as bars that
/// stack rides, runs, walks and the rest. Tapping a week hands back its Monday.
/// At the largest text sizes the words stand alone.
struct CardioTimeCard: View {
    let page: CardioPage
    let words: RunningWords
    let onTap: (String) -> Void

    private static let plot: CGFloat = 132
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                figures
                if !typeSize.isAccessibilitySize, longest > 0 {
                    chart
                    if page.families.count > 1 { legend }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var figures: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("This week").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
            Text(verbatim: lengthText(page.thisWeek?.seconds ?? 0))
                .numberStyle(.hero).foregroundStyle(Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            if let week = page.thisWeek, week.seconds > 0 {
                Text(verbatim: words.week(week)).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var longest: Double { page.chart.map(\.seconds).max() ?? 0 }

    private var chart: some View {
        let axis = CardioTimeAxis(longest: longest)
        return HStack(alignment: .top, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(page.chart) { week in
                        Button {
                            onTap(week.monday)
                        } label: {
                            bar(week, axis: axis)
                        }
                        .buttonStyle(.plain)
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
        let names = MilesCard.months(page.chart.map(\.monday))
        return HStack(spacing: 0) {
            ForEach(page.chart.indices, id: \.self) { index in
                Text(verbatim: names.first { $0.week == index }?.name ?? "")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: Space.s4) {
            ForEach(page.families, id: \.self) { family in
                HStack(spacing: Space.s1) {
                    Circle().fill(family.color).frame(width: 8, height: 8)
                    Text(verbatim: words.family(family)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var audio: ChartAudio {
        ChartAudio(
            title: String(localized: "Cardio time each week"), measure: String(localized: "Time"),
            points: page.chart.map {
                ChartAudio.Point(date: LocalDate.date(from: $0.monday) ?? .now, value: $0.seconds)
            }, continuous: false, spoken: { lengthText($0) })
    }
}

extension CardioFamily {
    /// The colour its time is drawn in, everywhere in History.
    var color: Color {
        switch self {
        case .ride: Palette.dataRide
        case .run: Palette.dataRun
        case .walk: Palette.dataWalk
        case .other: Palette.dataCardio
        }
    }
}
