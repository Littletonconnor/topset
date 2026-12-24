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

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                figures
                if !typeSize.isAccessibilitySize, page.chart.contains(where: { $0.seconds > 0 }) {
                    CardioWeekBars(weeks: page.chart, onTap: onTap)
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
