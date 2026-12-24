import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// This week as a bar: a plate for each day trained, bare steel for what the
/// program still plans, in the landscape at this hour. Medium adds the seven days.
/// On the Lock Screen, one ring that fills as the week does.
public struct WeekWidget: Widget {
    public static let kind = "week"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SnapshotProvider()) { entry in
            WeekView(week: entry.snapshot.week.current(at: entry.date), now: entry.date)
        }
        .configurationDisplayName("This week")
        .description("A plate on the bar for each day you train.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}

struct WeekView: View {
    let week: WidgetSnapshot.Week
    let now: Date
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular: WeekRing(week: week).containerBackground(for: .widget) { Color.clear }
        default:
            BarSceneWidget(date: now) { leading in
                bar(leading: leading)
            } words: { ink, quiet in
                VStack(alignment: .leading, spacing: 0) {
                    count(ink: ink, quiet: quiet)
                    if family == .systemMedium {
                        Spacer(minLength: 0)
                        WeekDots(week: week, now: now, ink: ink, quiet: quiet)
                            // Above the hills and below the end of the bar.
                            .padding(.bottom, Space.s5)
                    }
                }
            }
        }
    }

    private func count(ink: Color, quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("This week").font(.topsetFootnote.weight(.semibold)).foregroundStyle(quiet)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: "\(week.done)").numberStyle(.md).foregroundStyle(ink)
                Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(quiet)
            }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    /// A plate for each day trained, and bare steel for what is left.
    private func bar(leading: CGFloat) -> some View {
        let plates = (week.plates ?? []).map { LoadedBar.Plate(color: .blue, name: $0) }
        return LoadedBar(
            plates: plates, planned: WeekLoadBar.room(done: plates.count, planned: week.target), leading: leading)
    }

    /// "of 4" against a plan; "workouts" without one.
    private var unit: String {
        week.target.map { "of \($0)" } ?? (week.done == 1 ? "workout" : "workouts")
    }
}

/// The week on the Lock Screen: one thin ring with an arc per planned
/// workout, filled as each is done, round the count. Without a plan, a full
/// ring when anything is logged. Drawn in the system tint, so done is the
/// primary style and to-do the faint one.
struct WeekRing: View {
    let week: WidgetSnapshot.Week

    var body: some View {
        let arcs = max(week.target ?? 1, 1)
        let filled = week.target == nil ? (week.done > 0 ? 1 : 0) : min(week.done, arcs)
        ZStack {
            ForEach(0..<arcs, id: \.self) { index in
                Circle()
                    .trim(from: Self.start(index, of: arcs), to: Self.end(index, of: arcs))
                    .stroke(style: StrokeStyle(lineWidth: Self.rim, lineCap: arcs == 1 ? .butt : .round))
                    .rotationEffect(.degrees(-90))
                    .foregroundStyle(index < filled ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                    .widgetAccentable(index < filled)
            }
            .padding(Self.rim / 2 + 1)
            Text(verbatim: "\(week.done)").font(.system(.title, design: .rounded, weight: .bold))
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

    private static let gap: CGFloat = 0.06
    private static let rim: CGFloat = 6
}

#Preview("Small", as: .systemSmall) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}

#Preview("Medium", as: .systemMedium) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}

#Preview("Lock Screen", as: .accessoryCircular) {
    WeekWidget()
} timeline: {
    SnapshotEntry.sample
}
