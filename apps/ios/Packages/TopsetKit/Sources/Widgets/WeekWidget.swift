import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// This week: workouts done against the program's plan, the seven days, and
/// what comes next. On the Lock Screen, a ring of workouts done or a line
/// with the days.
public struct WeekWidget: Widget {
    public static let kind = "week"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            WeekView(week: entry.snapshot.week, now: entry.date)
        }
        .configurationDisplayName("This week")
        .description("Workouts done this week, the days trained and the next one.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

struct WeekView: View {
    let week: WidgetSnapshot.Week
    let now: Date
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content.containerBackground(for: .widget) { Palette.surface1 }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: "This week", accent: true)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: "\(week.done)").numberStyle(.lg).foregroundStyle(Palette.ink)
                if let target = week.target {
                    Text(verbatim: "of \(target)").numberStyle(.sm).foregroundStyle(Palette.ink3)
                }
            }
            .padding(.top, Space.s1)
            Text(verbatim: week.done == 1 ? "workout" : "workouts").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Spacer(minLength: Space.s1)
            WeekDots(week: week, now: now)
            Text(verbatim: week.next.map { "Next · \($0)" } ?? "No plan yet")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(1)
                .padding(.top, Space.s2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: "This week · \(WidgetText.sessions(week))").font(.caption2.weight(.bold)).widgetAccentable()
            Text(verbatim: week.next.map { "Next: \($0)" } ?? "No plan yet").font(.headline).lineLimit(1)
            WeekDots(week: week, now: now, size: 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var circular: some View {
        let target = Double(max(week.target ?? week.done, 1))
        return Gauge(value: min(Double(week.done), target), in: 0...target) {
            Text(verbatim: "Week")
        } currentValueLabel: {
            Text(verbatim: week.target.map { "\(week.done)/\($0)" } ?? "\(week.done)")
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

#Preview("Lock Screen", as: .accessoryRectangular) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}
