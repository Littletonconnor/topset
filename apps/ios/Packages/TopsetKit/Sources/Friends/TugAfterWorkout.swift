import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A tug of war on Workout complete: the sets just finished pull the rope the
/// lifter's way, then it says who is ahead and what is left.
struct TugAfterWorkout: View {
    let state: FriendsState
    /// The finished workout's day, "2026-12-24".
    let today: String

    @Environment(\.modelContext) private var context
    @State private var step: RopeStep?
    /// The rope moves once the screen is up.
    @State private var pulled = false

    var body: some View {
        // The empty view keeps `onAppear` alive before there is a step to draw.
        VStack(spacing: 0) {
            if let step { card(step) }
        }
        .onChange(of: state.version, initial: true) {
            step = RopeStep(
                state.challenges, tab: state.tab, own: OwnWeek.read(in: context, for: state.challenges),
                monday: FriendsWeek.monday(),
                today: today)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            pulled = true
        }
    }

    private func card(_ step: RopeStep) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            RacePicture(kind: .workouts, sides: (pulled ? step.after : step.before).sides)
                .frame(height: 170)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: step.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                DottedText(verbatim: step.detail(today: today)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(Space.s4)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
