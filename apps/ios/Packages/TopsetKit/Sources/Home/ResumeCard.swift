import DesignSystem
import Store
import SwiftUI

/// The workout still running, with a live timer, so a lifter who left the app
/// mid-session finds the way back at the top of Home.
struct ResumeCard: View {
    let workout: Workout
    let onResume: () -> Void

    var body: some View {
        Button(action: onResume) {
            HStack(spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    SectionLabel("In progress", accent: true)
                    Text(verbatim: workout.name).font(.topsetTitle2).foregroundStyle(Palette.ink)
                    HStack(spacing: Space.s1) {
                        Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                            .monospacedDigit()
                        Text("· ^[\(loggedSets) set](inflect: true) logged")
                    }
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.ink3)
            }
            .padding(Space.s4)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            .contentShape(.rect(cornerRadius: Radius.lg))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the workout")
    }

    private var loggedSets: Int {
        workout.exercises.reduce(0) { $0 + $1.sets.count(where: \.isLogged) }
    }
}
