import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// Next workout: today's plan, the workout running, or what comes next. On
/// the Home Screen in three sizes, on the Lock Screen as a rectangle and a
/// line over the clock. Tapping opens the running workout, else Home.
public struct TodayWidget: Widget {
    public static let kind = "today"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            TodayView(entry: entry)
        }
        .configurationDisplayName("Next workout")
        .description("Today's workout, the one running, or the next one planned.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    private var state: TodayState { TodayState(entry.snapshot, now: entry.date) }

    var body: some View {
        content
            .containerBackground(for: .widget) { Palette.surface1 }
            .widgetURL(DeepLink.workout.url)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text(verbatim: state.inline(now: entry.date))
        case .accessoryRectangular:
            TodayRectangle(state: state, now: entry.date)
        case .systemMedium:
            TodayMedium(state: state, now: entry.date)
        case .systemLarge:
            TodayLarge(state: state, week: entry.snapshot.week, now: entry.date)
        default:
            TodaySmall(state: state, now: entry.date)
        }
    }
}

/// Next workout on the Lock Screen: an eyebrow, the one thing to know, and a
/// line of context. Tinted by the system, so it draws in one colour.
struct TodayRectangle: View {
    let state: TodayState
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: eyebrow).font(.caption2.weight(.bold)).widgetAccentable()
            Text(verbatim: title).font(.headline).lineLimit(1)
            Text(verbatim: detail).font(.caption).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var eyebrow: String {
        switch state {
        case .today: "Today"
        case .noProgram: "Topset"
        default: state.eyebrow(now: now)
        }
    }

    private var title: String {
        switch state {
        case .running(let running): running.figure.map { "Next: \($0)" } ?? running.name
        case .done(let done): [done.name, done.topSet].compactMap(\.self).joined(separator: " · ")
        case .rest(let session): "Next: \(session.name)"
        case .noProgram: "No program yet"
        default: state.title
        }
    }

    private var detail: String {
        switch state {
        case .running(let running):
            [running.exercise, running.setText?.lowercased()].compactMap(\.self).joined(separator: " · ")
        case .noProgram: "Ask your AI for one"
        default: state.detail(now: now)
        }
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
