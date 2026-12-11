import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// The next session: on the Home Screen with its first exercises, on the
/// Lock Screen as its name and size. Tapping opens the app on Home.
public struct TodayWidget: Widget {
    public static let kind = "today"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            TodayView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Your next session and its first exercises.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) { Palette.surface1 }
            .widgetURL(entry.snapshot.workoutRunning ? DeepLink.workout.url : nil)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text(verbatim: inline)
        case .accessoryRectangular:
            rectangular
        case .systemMedium:
            HStack(alignment: .top, spacing: Space.s4) {
                summary
                exercises(limit: 3)
            }
        default:
            summary
        }
    }

    private var session: WidgetSnapshot.Session? { entry.snapshot.next }

    private var heading: String {
        if entry.snapshot.workoutRunning { return "Workout running" }
        guard let session else { return "Next session" }
        return WidgetText.when(session, now: entry.date)
    }

    private var inline: String {
        if entry.snapshot.workoutRunning { return "Workout running" }
        guard let session else { return "No session planned" }
        return "\(session.name) · \(WidgetText.when(session, now: entry.date))"
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            WidgetLabel(text: heading, accent: true)
            Spacer(minLength: 0)
            Text(verbatim: session?.name ?? "Nothing planned")
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(verbatim: session?.detail ?? "Plan a week in Topset to see it here.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(2)
            if let week = session?.week {
                Text(verbatim: week).font(.topsetMicro).foregroundStyle(Palette.ink3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func exercises(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            ForEach(Array((session?.exercises ?? []).prefix(limit).enumerated()), id: \.offset) { _, exercise in
                HStack(spacing: Space.s2) {
                    ExerciseIcon(exercise.id, size: 28, style: .plain)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: exercise.name).font(.topsetFootnote.weight(.semibold)).lineLimit(1)
                        Text(verbatim: [exercise.target, exercise.load].compactMap(\.self).joined(separator: " · "))
                            .font(.topsetMicro)
                            .foregroundStyle(Palette.ink2)
                            .lineLimit(1)
                    }
                }
            }
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: heading.uppercased()).font(.topsetMicro).widgetAccentable()
            Text(verbatim: session?.name ?? "Nothing planned").font(.headline).lineLimit(1)
            Text(verbatim: session?.detail ?? "Plan a week in Topset").font(.caption).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Small", as: .systemSmall) {
    TodayWidget()
} timeline: {
    SnapshotEntry.sample
}

#Preview("Medium", as: .systemMedium) {
    TodayWidget()
} timeline: {
    SnapshotEntry.sample
}
