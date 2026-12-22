import Charts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Distance each week as bars, runs at the bottom and walks stacked on top,
/// with this week's total over its bar. Tapping a week hands back its Monday.
struct MilesChart: View {
    let weeks: [RunWeek]
    let onTap: (String) -> Void
    private let unit = RunUnit(.current)

    /// One coloured piece of a week's bar, in miles or km.
    nonisolated struct Piece: Hashable, Identifiable {
        let monday: String
        let isWalk: Bool
        let from: Double
        let to: Double
        /// The bar's top piece, which has the rounded corners.
        let isTop: Bool
        var id: String { "\(monday) \(isWalk)" }
    }

    var body: some View {
        let pieces = Self.pieces(weeks, unit: unit)
        let dates = Self.dates(weeks)
        let total = weeks.last?.metres ?? 0
        Chart {
            ForEach(pieces) { piece in
                BarMark(
                    x: .value("Week", dates.starts[piece.monday] ?? .now, unit: .weekOfYear, calendar: .iso),
                    yStart: .value("From", piece.from), yEnd: .value("Distance", piece.to), width: .ratio(0.7)
                )
                .foregroundStyle(piece.isWalk ? Palette.dataWalk : Palette.dataRun)
                .clipShape(
                    .rect(
                        topLeadingRadius: piece.isTop ? Radius.sm / 3 : 0,
                        topTrailingRadius: piece.isTop ? Radius.sm / 3 : 0)
                )
                .annotation(
                    position: .top, spacing: Space.s1,
                    overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))
                ) {
                    if piece.isTop, piece.monday == weeks.last?.monday {
                        Text(verbatim: DistanceUnit.long.text(total))
                            .font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                            .fixedSize()
                    }
                }
            }
        }
        .chartXScale(domain: dates.range)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3])).foregroundStyle(Palette.separator)
                AxisValueLabel().foregroundStyle(Palette.ink3)
            }
        }
        .chartXAxis {
            AxisMarks(values: ChartTicks.dates(in: dates.range)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Palette.ink3)
            }
        }
        .chartGesture { proxy in
            SpatialTapGesture().onEnded { tap in
                guard let date = proxy.value(atX: tap.location.x, as: Date.self) else { return }
                onTap(LocalDay.weekStart(LocalDate.string(for: date)))
            }
        }
        .frame(height: 170)
        .accessibilityElement()
        .accessibilityLabel(Text("Distance each week"))
        .accessibilityValue(Text(verbatim: String(localized: "This week \(DistanceUnit.long.text(total))")))
        .accessibilityChartDescriptor(
            ChartAudio(
                title: String(localized: "Distance each week"), measure: String(localized: "Distance"),
                unit: unit.rawValue,
                points: weeks.map {
                    ChartAudio.Point(date: dates.starts[$0.monday] ?? .now, value: $0.metres / unit.metres)
                }, continuous: false))
    }

    /// Each week's pieces, with a sliver of space between a run and the walk on top of it.
    nonisolated static func pieces(_ weeks: [RunWeek], unit: RunUnit) -> [Piece] {
        let gap = (weeks.map(\.metres).max() ?? 0) / unit.metres * 0.012
        return weeks.flatMap { week in
            let run = week.runMetres / unit.metres
            let top = week.metres / unit.metres
            var pieces: [Piece] = []
            if run > 0 {
                pieces.append(
                    Piece(monday: week.monday, isWalk: false, from: 0, to: run, isTop: week.walkMetres <= 0))
            }
            if week.walkMetres > 0 {
                let from = run > 0 ? min(run + gap, top) : 0
                pieces.append(Piece(monday: week.monday, isWalk: true, from: from, to: top, isTop: true))
            }
            return pieces
        }
    }

    /// Each Monday as a date, and the span from the first to the end of the last week.
    private static func dates(_ weeks: [RunWeek]) -> (starts: [String: Date], range: ClosedRange<Date>) {
        let starts = weeks.compactMap { week in LocalDate.date(from: week.monday).map { (week.monday, $0) } }
        let first = starts.first?.1 ?? .now
        let last = starts.last?.1 ?? first
        let end = Calendar.iso.date(byAdding: .day, value: 7, to: last) ?? last
        return (Dictionary(starts) { first, _ in first }, first...end)
    }
}
