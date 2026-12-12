import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One month of History. Its query is fixed to the month, so moving months
/// makes a new view with a new query.
struct MonthView: View {
    let grid: MonthGrid
    let onMove: (Int) -> Void

    @Environment(\.modelContext) private var context
    @Query private var workouts: [Workout]
    @State private var deleting: Workout?
    /// The month's totals and rows, made when its workouts change.
    @State private var summary = MonthSummary()

    init(month: Date, onMove: @escaping (Int) -> Void) {
        grid = MonthGrid(month: month)
        self.onMove = onMove
        _workouts = Query(WorkoutQuery.completed(in: grid.interval))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                MonthCalendar(grid: grid, trained: Set(workouts.map(\.localDate)), onMove: onMove)
                stats
                list
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .onChange(of: MonthSummary.key(workouts), initial: true) {
            summary = MonthSummary(workouts, interval: grid.interval, now: .now)
        }
        .confirmationDialog(
            "Delete this workout?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible,
            presenting: deleting
        ) { workout in
            Button("Delete workout", role: .destructive) { WorkoutLog(context: context).delete(workout) }
        } message: { _ in
            Text("Its sets leave your history and your AI's record. This can't be undone.")
        }
    }

    /// The month in three numbers, under a title that says what they count.
    @ViewBuilder
    private var stats: some View {
        if summary.workouts > 0 {
            VStack(alignment: .leading, spacing: Space.s3) {
                HStack(alignment: .firstTextBaseline) {
                    Text("This month").font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.s2)
                    if let perWeek = summary.perWeek {
                        Text(verbatim: perWeek).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                HStack(spacing: Space.s2) {
                    StatTile("Workouts", value: summary.workouts.formatted())
                    StatTile("Working sets", value: summary.workingSets.formatted())
                    StatTile("Volume", value: FigureText.tonnage(summary.tonnageLb), unit: "lb")
                }
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        if summary.rows.isEmpty {
            ContentUnavailableView {
                Label("No workouts this month", systemImage: "calendar")
            } description: {
                Text("Every workout you finish lands on this calendar.")
            }
        } else {
            VStack(spacing: 0) {
                ForEach(summary.rows) { row in
                    if row.id != summary.rows.first?.id {
                        Divider().padding(.leading, Space.s4 + 40 + Space.s3)
                    }
                    NavigationLink(value: row.workout) { WorkoutRow(row: row) }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Delete workout", systemImage: "trash", role: .destructive) {
                                deleting = row.workout
                            }
                        }
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }
}

/// A finished workout: its date, name, length and sets, and its top set.
private struct WorkoutRow: View {
    let row: MonthSummary.Row

    var body: some View {
        HStack(spacing: Space.s3) {
            DateTile(date: row.date)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: row.detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                if let top = row.topSet {
                    Label {
                        Text(verbatim: top).monospacedDigit().lineLimit(1)
                    } icon: {
                        Image(systemName: "trophy.fill").foregroundStyle(Palette.accentText)
                    }
                    .font(.topsetFootnote.weight(.medium))
                    .foregroundStyle(Palette.ink)
                    .labelStyle(.titleAndIcon)
                }
            }
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
    }
}
