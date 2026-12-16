import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// This week: workouts done against the program's plan and the seven days.
/// On the Lock Screen, a ring with one arc per planned workout.
public struct WeekWidget: Widget {
    public static let kind = "week"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            WeekView(week: entry.snapshot.week, now: entry.date)
        }
        .configurationDisplayName("This week")
        .description("Workouts done this week and the days trained.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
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
        case .accessoryCircular: WeekRing(week: week)
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: "This week", accent: true)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: "\(week.done)").numberStyle(.lg).foregroundStyle(Palette.ink)
                Text(verbatim: unit).font(.topsetTitle3).foregroundStyle(Palette.ink2)
            }
            .padding(.top, Space.s1)
            Spacer(minLength: Space.s1)
            WeekDots(week: week, now: now)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// "of 4" against a plan; "workouts" without one.
    private var unit: String {
        week.target.map { "of \($0)" } ?? (week.done == 1 ? "workout" : "workouts")
    }
}

/// The week on the Lock Screen: one arc per planned workout, filled as each
/// is done, with the count in the middle. Without a plan, a full ring when
/// anything is logged. Drawn in the system tint, so done is the primary
/// style and to-do the faint one.
struct WeekRing: View {
    let week: WidgetSnapshot.Week

    var body: some View {
        let arcs = max(week.target ?? 1, 1)
        let filled = week.target == nil ? (week.done > 0 ? 1 : 0) : min(week.done, arcs)
        ZStack {
            AccessoryWidgetBackground()
            ForEach(0..<arcs, id: \.self) { index in
                Circle()
                    .trim(from: Self.start(index, of: arcs), to: Self.end(index, of: arcs))
                    .stroke(style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .foregroundStyle(index < filled ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                    .widgetAccentable(index < filled)
            }
            .padding(5)
            VStack(spacing: -2) {
                Text(verbatim: "\(week.done)").font(.system(.title2, design: .rounded, weight: .bold))
                if let target = week.target {
                    Text(verbatim: "of \(target)").font(.caption2.weight(.semibold)).minimumScaleFactor(0.9)
                        .foregroundStyle(
                            .secondary)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "\(WidgetText.sessions(week)) workouts this week"))
    }

    /// Where an arc starts and ends, as a share of the circle, leaving a gap
    /// between arcs; one arc is the whole circle.
    static func start(_ index: Int, of count: Int) -> CGFloat {
        count == 1 ? 0 : CGFloat(index) / CGFloat(count) + gap / 2
    }

    static func end(_ index: Int, of count: Int) -> CGFloat {
        count == 1 ? 1 : CGFloat(index + 1) / CGFloat(count) - gap / 2
    }

    private static let gap: CGFloat = 0.04
}

#Preview("Small", as: .systemSmall) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}

#Preview("Lock Screen", as: .accessoryCircular) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}
