import DesignSystem
import Foundation
import Store
import SwiftUI

/// A lift's page: its pins on the sky, then what to do next time, the latest
/// workouts, and one list that leads to the level and how to do it.
extension ExerciseScreen {
    var liftPage: some View {
        LiftSkyPage(
            exerciseID: exerciseID, title: Catalog.name(exerciseID), picture: picture,
            isEmpty: history?.sessions.isEmpty == true, emptyNote: String(localized: "Your first time"),
            period: span, periods: periods, selected: $selected
        ) {
            // Next time is known before the workouts are read, so the page is never bare.
            if history != nil || nextTime != nil {
                if let pinned { PinnedNote(text: pinned) }
                NextTimeCard(next: nextTime, isFirst: history?.sessions.isEmpty == true)
            }
            if history != nil {
                if !rows.isEmpty { LatestWorkouts(rows: rows) { showsSessions = true } }
                links
            }
        }
    }

    private var links: some View {
        VStack(spacing: 0) {
            // A level comes from sets, so before the first there is none to open.
            if !rows.isEmpty { LevelRow(exerciseID: exerciseID) }
            GuideRow(exerciseID: exerciseID)
        }
        .cardSurface()
    }
}
