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

    private var stats: some View {
        let tonnage = workouts.reduce(0) { $0 + WorkoutQuery.figures(of: $1).tonnageLb }
        let perWeek = MonthGrid.perWeek(sessions: workouts.count, in: grid.interval, now: .now)
        return HStack(spacing: Space.s2) {
            StatTile("Sessions", value: workouts.count.formatted())
            StatTile("Per week", value: perWeek.formatted(.number.precision(.fractionLength(0...1))))
            StatTile("Tonnage", value: FigureText.tonnage(tonnage), unit: "lb")
        }
    }

    @ViewBuilder
    private var list: some View {
        if workouts.isEmpty {
            ContentUnavailableView {
                Label("No workouts this month", systemImage: "calendar")
            } description: {
                Text("Every workout you finish lands on this calendar.")
            }
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel("This month").padding(.horizontal, Space.s4)
                VStack(spacing: 0) {
                    ForEach(workouts) { workout in
                        if workout.id != workouts.first?.id {
                            Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                        }
                        NavigationLink(value: workout) { WorkoutRow(workout: workout) }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Delete workout", systemImage: "trash", role: .destructive) {
                                    deleting = workout
                                }
                            }
                    }
                }
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            }
        }
    }
}

/// "Push A" over "Wed 25 Nov · 15 sets · 20.9k lb".
private struct WorkoutRow: View {
    let workout: Workout

    var body: some View {
        let figures = WorkoutQuery.figures(of: workout)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: workout.name)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: detail(figures))
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.ink3)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
    }

    private func detail(_ figures: WorkoutFigures) -> String {
        let date = workout.startedAt.formatted(.dateTime.weekday().day().month())
        let sets = figures.workingSets == 1 ? "1 set" : "\(figures.workingSets) sets"
        return [date, sets, "\(FigureText.tonnage(figures.tonnageLb)) lb"].joined(separator: " · ")
    }
}
