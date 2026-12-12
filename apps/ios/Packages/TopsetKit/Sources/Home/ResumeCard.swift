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
                    Text(verbatim: "\(workout.name) is still going").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    HStack(spacing: Space.s1) {
                        Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
                            .monospacedDigit()
                        Text("· ^[\(loggedSets) set](inflect: true) logged")
                    }
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                }
                Spacer()
                Text("Resume").font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, Space.s3).frame(minHeight: 34)
                    .background(Palette.accent, in: .capsule)
            }
            .padding(Space.s4)
            .homeCard()
            .overlay { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accentText, lineWidth: 2) }
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the workout")
    }

    private var loggedSets: Int {
        workout.exercises.reduce(0) { $0 + $1.sets.count(where: \.isLogged) }
    }
}
