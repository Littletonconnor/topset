import DesignSystem
import Store
import SwiftUI

/// The day History opened an exercise from, with every set done that day,
/// on top of the Exercise screen.
struct ExerciseDayCard: View {
    /// That day's sessions of the exercise, earliest first.
    let sessions: [ExerciseHistory.Session]

    var body: some View {
        if let first = sessions.first {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(first.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                ForEach(sessions) { session in
                    SetChips(chips: DaySummary.chips(session.sets))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .background(Palette.accentText.opacity(0.12), in: .rect(cornerRadius: Radius.xl))
            .accessibilityElement(children: .combine)
        }
    }
}
