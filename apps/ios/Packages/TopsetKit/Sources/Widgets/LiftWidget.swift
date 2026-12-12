import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// One lift's estimated one-rep max and its six-month trend. Starts on the
/// most-trained lift; Edit Widget picks another. Tapping opens its history.
public struct LiftWidget: Widget {
    public static let kind = "lift"

    public init() {}

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: SelectLiftIntent.self, provider: LiftProvider()) { entry in
            LiftView(lift: entry.lift)
        }
        .configurationDisplayName("One lift")
        .description("A lift's estimated one-rep max and how it has moved.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct LiftView: View {
    let lift: WidgetSnapshot.Lift?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) { Palette.surface1 }
            .widgetURL(lift.flatMap { DeepLink.exercise($0.id).url })
    }

    private var figure: String { lift.map { String(Int($0.e1rmLb.rounded())) } ?? "–" }
    private var change: String? { lift.flatMap { WidgetText.change($0.changeLb) }.map { "\($0) in 6 months" } }
    private var hasTrend: Bool { (lift?.history.count ?? 0) > 1 }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Text(verbatim: figure).font(.system(.title3, design: .rounded, weight: .heavy))
                Text(verbatim: lift?.shortName ?? "e1RM").font(.system(size: 10, weight: .semibold)).lineLimit(1)
            }
            .widgetAccentable()
        case .accessoryRectangular:
            rectangular
        case .systemMedium:
            if hasTrend, let lift {
                HStack(spacing: Space.s4) {
                    summary.frame(width: 120, alignment: .leading)
                    detail(lift)
                }
            } else {
                summary
            }
        default:
            VStack(alignment: .leading, spacing: 0) {
                summary
                if hasTrend, let lift {
                    Sparkline(values: lift.history).frame(maxHeight: 44)
                }
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: lift?.name ?? "One lift", accent: true)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: figure).numberStyle(.lg).foregroundStyle(lift == nil ? Palette.ink3 : Palette.ink)
                if lift != nil { Text(verbatim: "lb").font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            }
            .padding(.top, Space.s1)
            Text(verbatim: "Est. 1RM").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Spacer(minLength: Space.s1)
            if let change {
                Text(verbatim: change).font(.topsetFootnote.weight(.bold)).foregroundStyle(Palette.accentText)
            } else if !hasTrend {
                Text(verbatim: "Log it on 3 days to see the trend.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func detail(_ lift: WidgetSnapshot.Lift) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Sparkline(values: lift.history)
            HStack(alignment: .bottom) {
                set("Last", lift.last)
                Spacer(minLength: Space.s2)
                set("Best", lift.best)
            }
        }
    }

    @ViewBuilder private func set(_ label: String, _ text: String?) -> some View {
        if let text {
            VStack(alignment: label == "Best" ? .trailing : .leading, spacing: 0) {
                Text(verbatim: label).font(.topsetMicro).foregroundStyle(Palette.ink3)
                Text(verbatim: text).font(.topsetFootnote.weight(.bold)).foregroundStyle(Palette.ink)
            }
        }
    }

    private var rectangular: some View {
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "\(lift?.shortName ?? "Lift") · e1RM").font(.caption2.weight(.bold)).widgetAccentable()
                Text(verbatim: figure).font(.system(.title2, design: .rounded, weight: .heavy))
                Text(verbatim: lift.flatMap { WidgetText.change($0.changeLb) } ?? "Log a few sessions").font(.caption)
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
