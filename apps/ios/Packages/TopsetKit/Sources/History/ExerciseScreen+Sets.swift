import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The Sets a week tab.
extension ExerciseScreen {
    /// Sets a week: hard sets each week, your muscles this week, how hard,
    /// and the weeks.
    @ViewBuilder
    func setsPage(_ history: ExerciseHistory) -> some View {
        let weeks = weekSets.weeks
        ChartCard(
            period: $period, periods: periods, label: String(localized: "Hard sets · this week"),
            value: WeekSets.setsText(weekSets.thisWeek), unit: weekSets.thisWeek == 1 ? "set" : "sets",
            detail: weeks.first.map {
                ChartDetail.note("\(WeekSets.setsText(weekSets.average)) a week \(Self.since($0.start))")
            } ?? .empty
        ) {
            if weeks.count >= 2 {
                WeekBars(weeks: weeks, average: weekSets.average)
            }
        }
        let muscles = muscleWeek
        if !muscles.isEmpty {
            sectionTitle("Your muscles this week")
            MuscleWeekCard(rows: muscles)
        }
        let total = weekSets.effort.map(\.sets).reduce(0, +)
        if total > 0 {
            sectionTitle("How hard", trailing: weeks.first.map { "\(total) sets \(Self.since($0.start))" })
            EffortCard(effort: weekSets.effort)
        }
        if !weeks.isEmpty {
            sectionTitle("Weeks")
            WeeksCard(weeks: Array(weeks.reversed().prefix(4)), more: weeks.count > 4 ? weeks.count : nil) {
                showsWeeks = true
            }
        }
    }

    /// Each group this lift works, from every lift logged this week.
    private var muscleWeek: [MuscleWeek] {
        guard let input = exercise?.input else { return [] }
        let done = thisWeek.flatMap { workout in
            workout.orderedExercises.map { entry in
                (id: entry.exerciseID, name: entry.name, sets: entry.orderedSets.filter(\.isLogged).map(\.input))
            }
        }
        return MuscleWeek.rows(for: input, done: done, input: { Catalog.exercise($0)?.input })
    }
}
