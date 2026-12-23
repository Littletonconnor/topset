import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// One lift's estimated one-rep max over the bar as its best set loaded it,
/// or over the lifter doing it. Starts on the
/// most-trained lift; Edit Widget picks another. Tapping opens its history.
public struct LiftWidget: Widget {
    public static let kind = "lift"

    public init() {}

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: SelectLiftIntent.self, provider: LiftProvider()) { entry in
            LiftView(lift: entry.lift, date: entry.date)
        }
        .configurationDisplayName("One lift")
        .description("A lift's est. max, over the bar that set it.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct LiftView: View {
    let lift: WidgetSnapshot.Lift?
    let date: Date
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .widgetURL(lift.flatMap { DeepLink.exercise($0.id).url })
    }

    private var figure: String { lift.map(WidgetText.figure) ?? "–" }
    /// "Est. max · +12 lb", or "Est. max" with no change to show.
    private var estimate: String {
        guard let change = lift.flatMap({ WidgetText.change($0) }) else { return "Est. max" }
        return "Est. max · \(change)"
    }
    private var hasTrend: Bool { (lift?.history.count ?? 0) > 1 }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Text(verbatim: figure).font(.system(.title3, design: .rounded, weight: .bold))
                Text(verbatim: lift?.shortName ?? "Est. max").font(.caption2.weight(.semibold)).lineLimit(1)
                    .minimumScaleFactor(0.9)
            }
            .widgetAccentable()
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            rectangular.containerBackground(for: .widget) { Color.clear }
        default:
            if let lift, let plates = lift.plates {
                onTheBar(lift, plates)
            } else {
                SceneWidget(exerciseID: lift?.id ?? "back-squat", date: date) { ink, quiet in
                    summary(ink: ink, quiet: quiet)
                }
            }
        }
    }

    /// The best set as it was loaded, under the estimate it gives. Medium has
    /// room for the trend too.
    private func onTheBar(_ lift: WidgetSnapshot.Lift, _ plates: [Double]) -> some View {
        let medium = family == .systemMedium
        let bar = StillPicture {
            WeightBar(
                plates: plates.map { WeightPlate($0, metric: lift.isMetric) }, leading: medium ? 146 : 6)
        }
        return Group {
            if medium {
                bar
            } else {
                bar.frame(height: 92).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        }
        // Past the margins, so the bar runs off the widget's edges.
        .padding(-Self.margin)
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: Space.s1) {
                summary(ink: Palette.ink, quiet: Palette.ink2)
                if medium {
                    if hasTrend { Sparkline(values: lift.history).frame(maxHeight: 34) }
                    if let best = lift.best {
                        Text(verbatim: "Best \(best)")
                            .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
                    }
                }
            }
            .frame(width: medium ? 130 : nil, alignment: .leading)
        }
        .containerBackground(for: .widget) { Palette.surface1 }
    }

    /// The system's own margin round a Home Screen widget.
    private static let margin: CGFloat = 16

    private func summary(ink: Color, quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: lift?.name ?? "One lift").font(.topsetFootnote.weight(.semibold)).foregroundStyle(quiet)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: figure).numberStyle(.md).foregroundStyle(ink)
                if let lift { Text(verbatim: lift.unitSymbol).font(.topsetFootnote).foregroundStyle(quiet) }
            }
            Text(verbatim: lift == nil ? "Log a few workouts" : estimate).font(.topsetFootnote).foregroundStyle(quiet)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .accessibilityElement(children: .combine)
    }

    private var rectangular: some View {
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "\(lift?.shortName ?? "Lift") · Est. max").font(.caption2.weight(.bold))
                    .widgetAccentable()
                Text(verbatim: figure).font(.system(.title2, design: .rounded, weight: .bold))
                Text(verbatim: lift.flatMap { WidgetText.change($0) } ?? "Log a few workouts").font(.caption)
            }
            if hasTrend, let lift {
                Sparkline(values: lift.history)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Small", as: .systemSmall) {
    LiftWidget()
} timeline: {
    LiftEntry(date: .now, lift: WidgetSamples.lift)
    LiftEntry(date: .now, lift: nil)
}

#Preview("Medium", as: .systemMedium) {
    LiftWidget()
} timeline: {
    LiftEntry(date: .now, lift: WidgetSamples.lift)
}
