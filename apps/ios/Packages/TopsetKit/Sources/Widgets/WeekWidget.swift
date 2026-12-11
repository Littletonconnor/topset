import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// This week: sessions done against the program's plan, the days trained and
/// the tonnage. On the Lock Screen, a ring of sessions done.
public struct WeekWidget: Widget {
    public static let kind = "week"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            WeekView(week: entry.snapshot.week)
        }
        .configurationDisplayName("This week")
        .description("Sessions done this week and how much you lifted.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct WeekView: View {
    let week: WidgetSnapshot.Week
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryCircular {
                circular
            } else {
                small
            }
        }
        .containerBackground(for: .widget) { Palette.surface1 }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            WidgetLabel(text: "This week", accent: true)
            Spacer(minLength: 0)
            Text(verbatim: WidgetText.sessions(week)).numberStyle(.md).foregroundStyle(Palette.ink)
            Text(verbatim: week.done == 1 ? "session" : "sessions")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            Spacer(minLength: 0)
            days
            Text(verbatim: WidgetText.tonnage(week.tonnageLb)).font(.topsetMicro).foregroundStyle(Palette.ink3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var days: some View {
        HStack(spacing: 4) {
            ForEach(Array(week.trained.enumerated()), id: \.offset) { _, trained in
                Capsule()
                    .fill(trained ? Palette.accent : Palette.fillControlStrong)
                    .frame(height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "\(week.trained.filter(\.self).count) days trained"))
    }

    @ViewBuilder private var circular: some View {
        let target = Double(max(week.target ?? week.done, 1))
        Gauge(value: min(Double(week.done), target), in: 0...target) {
            Text(verbatim: "Week")
        } currentValueLabel: {
            Text(verbatim: "\(week.done)")
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }
}

#Preview("Small", as: .systemSmall) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}
