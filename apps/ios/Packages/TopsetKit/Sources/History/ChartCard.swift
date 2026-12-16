import DesignSystem
import SwiftUI

/// A lift's chart card, the way Health draws one: the range control on top,
/// then what the number is and over which range ("EST. 1RM · 6 MONTHS"), the
/// number, how it moved, and the chart. Touching the chart swaps the label
/// and number for the touched session.
/// How a chart card's number moved, or a plain line in its place.
enum ChartDetail: Equatable {
    /// "↑ 19 lb since Sep 4"; not `up` reads in grey without an arrow.
    case change(String, up: Bool, since: String)
    case note(String)
    case empty
}

struct ChartCard<ChartView: View>: View {
    let period: Binding<ExerciseScreen.Period>?
    let label: String
    let value: String
    var unit: String?
    var detail: ChartDetail = .empty
    @ViewBuilder let chart: () -> ChartView

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let period {
                Picker("Range", selection: period) {
                    ForEach(ExerciseScreen.Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, Space.s3)
            }
            VStack(alignment: .leading, spacing: 2) {
                SectionLabel(verbatim: label)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: value)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                        .foregroundStyle(Palette.ink)
                        .contentTransition(.numericText())
                    if let unit {
                        Text(verbatim: unit)
                            .font(.system(.title3, design: .rounded, weight: .semibold))
                            .foregroundStyle(Palette.ink3)
                    }
                }
                detailView
            }
            .accessibilityElement(children: .combine)
            chart().padding(.top, Space.s2)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    @ViewBuilder
    private var detailView: some View {
        switch detail {
        case .change(let text, let up, let since):
            HStack(spacing: Space.s1) {
                if up { Image(systemName: "arrow.up").font(.caption.weight(.bold)) }
                Text(verbatim: text)
                Text(verbatim: since).foregroundStyle(Palette.ink2).fontWeight(.medium)
            }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(up ? Palette.statusUp : Palette.ink2)
        case .note(let text):
            Text(verbatim: text)
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        case .empty:
            EmptyView()
        }
    }
}
