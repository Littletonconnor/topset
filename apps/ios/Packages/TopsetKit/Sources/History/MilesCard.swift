import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// This week's distance as the one big number, in the sky over the last 12
/// weeks drawn as a ridge you are at the end of. Tapping a week hands back
/// its Monday. At the largest text sizes the words stand alone.
struct MilesCard: View {
    let page: RunsAndWalksPage
    let words: RunningWords
    let onTap: (String) -> Void

    static let height: CGFloat = 300

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize || page.chart.allSatisfy({ $0.metres <= 0 }) {
            Card { figures(ink: Palette.ink, quiet: Palette.ink2).frame(maxWidth: .infinity, alignment: .leading) }
        } else {
            let light = TrailLight(at: .now)
            MilesRidge(
                weeks: page.chart.map(\.metres), months: Self.months(page.chart.map(\.monday)), light: light,
                onTap: { onTap(page.chart[$0].monday) }
            ) {
                ProfileAvatar(size: 34) {
                    Image(systemName: "figure.run")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.onPlate)
                        .frame(width: 34, height: 34)
                        .background(Palette.plateBlue, in: .circle)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text("Distance each week"))
            .accessibilityChartDescriptor(audio)
            .overlay(alignment: .topLeading) {
                figures(ink: light.ink, quiet: light.ink).padding(Space.s4).allowsHitTesting(false)
            }
            .frame(height: Self.height)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    private func figures(ink: Color, quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("This week").font(.topsetFootnote.weight(.semibold)).foregroundStyle(quiet)
            Text(verbatim: DistanceUnit.long.text(page.thisWeek?.metres ?? 0))
                .numberStyle(.hero).foregroundStyle(ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            if let week = page.thisWeek, week.metres > 0 {
                Text(verbatim: words.week(week)).font(.topsetCallout).foregroundStyle(quiet)
            }
            if Self.isFurthest(page.chart) {
                Text("Your furthest in \(page.chart.count) weeks").font(.topsetCallout).foregroundStyle(quiet)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var audio: ChartAudio {
        ChartAudio(
            title: String(localized: "Distance each week"), measure: String(localized: "Distance"),
            unit: words.unit.rawValue,
            points: page.chart.map {
                ChartAudio.Point(
                    date: LocalDate.date(from: $0.monday) ?? .now, value: $0.metres / words.unit.metres)
            }, continuous: false)
    }

    /// This week already beats every other on the ridge, and there are others to beat.
    static func isFurthest(_ weeks: [RunWeek]) -> Bool {
        guard let last = weeks.last?.metres, let before = weeks.dropLast().map(\.metres).max() else { return false }
        return before > 0 && last > before
    }

    /// Each month's name under its first whole week on a chart. The last
    /// week never starts one, because its name would run off the edge.
    static func months(_ mondays: [String]) -> [RidgeMonth] {
        let starts = mondays.map { LocalDate.date(from: $0) }
        return zip(starts, starts.dropFirst()).enumerated().compactMap { index, pair in
            guard let before = pair.0, let start = pair.1, index + 2 < mondays.count,
                !Calendar.current.isDate(before, equalTo: start, toGranularity: .month)
            else { return nil }
            return .init(week: index + 1, name: start.formatted(.dateTime.month(.abbreviated)))
        }
    }
}
