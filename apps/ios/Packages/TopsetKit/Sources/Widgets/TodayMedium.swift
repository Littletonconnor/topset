import Activities
import DesignSystem
import SwiftUI

/// Next workout, medium: the day, what's in it and its first two lifts
/// over the sky, with the lifter doing the first one on the right. A workout
/// running shows its next set instead of the list.
struct TodayMedium: View {
    let state: TodayState
    let now: Date

    var body: some View {
        SceneWidget(exerciseID: state.liftID, date: now) { ink, quiet in
            VStack(alignment: .leading, spacing: 0) {
                TodayWords(state: state, now: now, ink: ink, quiet: quiet)
                    .padding(.bottom, Space.s2)
                ForEach(lines, id: \.self) { line in
                    Text(verbatim: line)
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            // The lifter stands past this.
            .frame(maxWidth: 196, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    /// "Deadlift 315 lb" for each of the first two lifts, as many as end above the hills.
    private var lines: [String] {
        guard let session = state.session else { return [] }
        return session.exercises.prefix(2).map { TodayState.lift($0) }
    }
}
