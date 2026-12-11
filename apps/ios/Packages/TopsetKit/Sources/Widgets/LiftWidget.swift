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
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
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

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Text(verbatim: lift.map { String(Int($0.e1rmLb.rounded())) } ?? "–").font(.headline)
                Text(verbatim: lift?.shortName ?? "e1RM").font(.system(size: 9, weight: .semibold)).lineLimit(1)
            }
            .widgetAccentable()
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: (lift?.name ?? "One lift").uppercased()).font(.topsetMicro).widgetAccentable()
                Text(verbatim: lift.map { WidgetText.pounds($0.e1rmLb) } ?? "Log a lift").font(.headline)
                Text(verbatim: lift.flatMap { WidgetText.change($0.changeLb) }.map { "\($0) in 6 months" } ?? "e1RM")
                    .font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            WidgetLabel(text: lift?.name ?? "One lift", accent: true)
            Text(verbatim: lift.map { String(Int($0.e1rmLb.rounded())) } ?? "–")
                .numberStyle(.md)
                .foregroundStyle(Palette.ink)
            HStack(spacing: Space.s1) {
                Text(verbatim: "lb e1RM").font(.topsetMicro).foregroundStyle(Palette.ink3)
                if let change = lift.flatMap({ WidgetText.change($0.changeLb) }) {
                    Text(verbatim: change).font(.topsetMicro).foregroundStyle(Palette.accentText)
                }
            }
            Spacer(minLength: 0)
            if let lift, lift.history.count > 1 {
                Sparkline(values: lift.history).frame(maxHeight: 36)
            } else {
                Text(verbatim: "Log a few sessions to see a trend.").font(.topsetMicro).foregroundStyle(Palette.ink3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview("Small", as: .systemSmall) {
    LiftWidget()
} timeline: {
    LiftEntry(date: .now, lift: WidgetSamples.lift)
}
