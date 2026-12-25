import DesignSystem
import Foundation
import Store
import SwiftUI

/// A lift's page: every workout as a dot in the sky, then what to do next
/// time, and one list that leads to the level, how to do it and every workout.
extension ExerciseScreen {
    var liftPage: some View {
        LiftSkyPage(
            exerciseID: exerciseID, title: Catalog.name(exerciseID), lift: dots,
            isEmpty: history?.sessions.isEmpty == true, emptyNote: String(localized: "Your first time"),
            period: $period,
            periods: periods, selected: $selectedDot
        ) {
            // Next time is known before the workouts are read, so the page is never bare.
            if history != nil || nextTime != nil {
                if hasNotes { notes }
                NextTimeCard(next: nextTime, last: lastTime, isFirst: history?.sessions.isEmpty == true)
            }
            if history != nil { links }
        }
    }

    private var links: some View {
        VStack(spacing: 0) {
            // A level comes from sets, so before the first there is none to open.
            if !rows.isEmpty { LevelRow(exerciseID: exerciseID) }
            GuideRow(exerciseID: exerciseID, isLast: rows.isEmpty)
            if !rows.isEmpty {
                LinkRow(title: SessionNoun.workout.all(rows.count)) { showsSessions = true }
            }
        }
        .cardSurface()
    }
}
