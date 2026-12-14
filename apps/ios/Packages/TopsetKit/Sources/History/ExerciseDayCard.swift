import DesignSystem
import Store
import SwiftUI

/// The day History opened an exercise from, with every set done that day,
/// on top of the Exercise screen.
struct ExerciseDayCard: View {
    /// That day's sessions of the exercise, earliest first.
    let sessions: [ExerciseHistory.Session]
    let exerciseID: String

    var body: some View {
        if let first = sessions.first {
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    SectionLabel(
                        verbatim: first.date.formatted(.dateTime.weekday(.wide).month(.wide).day()), accent: true)
                    ForEach(sessions) { session in
                        SetChips(chips: DaySummary.chips(session.sets, exerciseID: exerciseID))
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}
