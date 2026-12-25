import SwiftUI
import WidgetKit

/// Topset on the watch face: a tap opens today's workout, or the one running.
/// It looks the same all day, so it never has to refresh.
public struct TodayComplication: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: StillProvider()) { _ in
            ComplicationView().containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Today's workout")
        .description("Opens today's workout, ready to start.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}

private nonisolated struct StillEntry: TimelineEntry {
    let date: Date
}

private nonisolated struct StillProvider: TimelineProvider {
    func placeholder(in context: Context) -> StillEntry { StillEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (StillEntry) -> Void) {
        completion(StillEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StillEntry>) -> Void) {
        completion(Timeline(entries: [StillEntry(date: .now)], policy: .never))
    }
}

private struct ComplicationView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("Topset", systemImage: "dumbbell.fill")
        case .accessoryCorner:
            icon.widgetLabel("Topset")
        default:
            ZStack {
                AccessoryWidgetBackground()
                icon
            }
        }
    }

    private var icon: some View {
        Image(systemName: "dumbbell.fill")
            .font(.title3)
            .widgetAccentable()
            .accessibilityLabel("Today's workout")
    }
}
