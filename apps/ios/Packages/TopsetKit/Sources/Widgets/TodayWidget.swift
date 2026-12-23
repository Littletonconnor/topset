import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// Next workout: today's plan, the workout running, or what comes next. On
/// the Home Screen small and medium, on the Lock Screen as a rectangle with
/// the first lift drawn and a line beside the date. Tapping opens the
/// running workout, else Home.
public struct TodayWidget: Widget {
    public static let kind = "today"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            TodayView(entry: entry)
        }
        .configurationDisplayName("Next workout")
        .description("Today's workout, the one running, or the next one planned.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    private var state: TodayState { TodayState(entry.snapshot, now: entry.date) }

    var body: some View {
        content
            .widgetURL(DeepLink.workout.url)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Label(state.inline(now: entry.date), systemImage: "dumbbell.fill")
                .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            TodayRectangle(state: state, now: entry.date).containerBackground(for: .widget) { Color.clear }
        case .systemMedium:
            TodayMedium(state: state, now: entry.date)
        default:
            TodaySmall(state: state, now: entry.date)
        }
    }
}

/// Next workout on the Lock Screen: the first lift's drawing beside two
/// lines, the workout and one detail. The system draws it in
/// one tint, so hierarchy comes from weight and the secondary style.
struct TodayRectangle: View {
    let state: TodayState
    let now: Date

    var body: some View {
        HStack(spacing: 8) {
            ExerciseIcon(state.liftID, size: 50)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: state.title).font(.headline).widgetAccentable()
                Text(verbatim: state.short(now: now)).font(.subheadline).foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Small", as: .systemSmall) {
    TodayWidget()
} timeline: {
    SnapshotEntry.sample
    SnapshotEntry.running
}

#Preview("Medium", as: .systemMedium) {
    TodayWidget()
} timeline: {
    SnapshotEntry.sample
    SnapshotEntry.running
}

#Preview("Lock Screen", as: .accessoryRectangular) {
    TodayWidget()
} timeline: {
    SnapshotEntry.sample
    SnapshotEntry.running
}
