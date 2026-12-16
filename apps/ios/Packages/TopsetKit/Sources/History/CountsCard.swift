import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Three counts in one card under "Days trained": this week, this month, this year.
struct CountsCard: View {
    @Query private var workouts: [Workout]
    /// Counted when the workouts change, so drawing only reads.
    @State private var counts = HistoryCounts()
    /// At the accessibility text sizes the three counts stack, so each label reads in full.
    @Environment(\.dynamicTypeSize) private var typeSize

    init(now: Date = .now) {
        _workouts = Query(WorkoutQuery.completed(in: HistoryCounts.interval(now: now)))
    }

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            cell(counts.week, "This week")
            rule
            cell(counts.month, "This month")
            rule
            cell(counts.year, "This year")
        }
        .fixedSize(horizontal: false, vertical: true)
        .cardSurface()
        .onChange(of: workouts.map(\.id), initial: true) { recount() }
        .onAppear { recount() }
    }

    /// A hairline between two counts, inset from the card's edges so the
    /// three read as one card, never three tiles.
    private var rule: some View {
        Divider().overlay(Palette.separator)
            .padding(typeSize.isAccessibilitySize ? .horizontal : .vertical, Space.s4)
    }

    /// Counts from this moment, so a screen left open past midnight or into
    /// a new week catches up when it appears again.
    private func recount() {
        counts = HistoryCounts(workouts.map(\.startedAt), now: .now)
    }

    private func cell(_ count: Int, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(count.formatted())
                .font(.system(.title, design: .rounded, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText())
            Text(label).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(count == 1 ? "1 day trained" : "\(count) days trained"))
    }
}
