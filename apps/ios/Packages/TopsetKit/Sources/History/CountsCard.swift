import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Three counts in one card: finished workouts this week, this month, this year.
struct CountsCard: View {
    @Query private var workouts: [Workout]
    private let now: Date
    /// Counted when the workouts change, so drawing only reads.
    @State private var counts = HistoryCounts()

    init(now: Date = .now) {
        self.now = now
        _workouts = Query(WorkoutQuery.completed(in: HistoryCounts.interval(now: now)))
    }

    var body: some View {
        HStack(spacing: 0) {
            cell(counts.week, "This week")
            Divider().overlay(Palette.separator)
            cell(counts.month, "This month")
            Divider().overlay(Palette.separator)
            cell(counts.year, "This year")
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        .onChange(of: workouts.map(\.id), initial: true) {
            counts = HistoryCounts(workouts.map(\.startedAt), now: now)
        }
    }

    private func cell(_ count: Int, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(count.formatted())
                .font(.system(.title, design: .rounded, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText())
            Text(label).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(count == 1 ? "1 workout" : "\(count) workouts"))
    }
}
