import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A workouts challenge on Workout complete: the lifter's face climbs from
/// where it was by the sets just finished, then says whom it passed and what is left.
struct ClimbAfterWorkout: View {
    let state: FriendsState
    /// The finished workout's day, "2026-12-24".
    let today: String

    @Environment(\.modelContext) private var context
    @State private var step: ClimbStep?
    /// The face sets off once the screen is up.
    @State private var climbed = false

    var body: some View {
        // The empty view keeps `onAppear` alive before there is a step to draw.
        VStack(spacing: 0) {
            if let step { card(step) }
        }
        .onChange(of: state.version, initial: true) {
            step = ClimbStep(
                state.challenges, tab: state.tab, own: OwnWeek.read(in: context, for: state.challenges),
                monday: FriendsWeek.monday(),
                today: today)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            climbed = true
        }
    }

    private func card(_ step: ClimbStep) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            RacePicture(kind: .workouts, sides: (climbed ? step.after : step.before).sides, faceSize: 34)
                .frame(height: 170)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: step.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: step.detail(today: today)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(Space.s4)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
