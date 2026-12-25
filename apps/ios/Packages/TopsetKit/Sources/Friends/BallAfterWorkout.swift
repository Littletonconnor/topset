import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The ball on Workout complete, once the server has the workout that lets
/// the lifter throw it: whom to throw it to, and one tap to. It leaves once it is thrown.
struct BallAfterWorkout: View {
    let state: FriendsState
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @State private var race: Race?
    @State private var catcher: String?

    var body: some View {
        // The empty view keeps `onChange` alive before there is a ball to throw.
        VStack(spacing: 0) {
            if let race { card(race) }
        }
        .onChange(of: state.version, initial: true) {
            let week = FriendsWeek(tab: state.tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            race = state.challenges.running.compactMap { Race($0, week: week) }.first { !$0.catchers.isEmpty }
        }
    }

    private func card(_ race: Race) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            RacePicture(kind: .ball, sides: race.sides, game: race.throwing(to: catcher)).frame(height: 170)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(verbatim: GameText.headline(race)).font(.topsetTitle3).foregroundStyle(Palette.ink)
                GamePanel(
                    race: race, catcher: $catcher,
                    play: { RaceText.refusal(await sync.playChallenge(race.id, $0)) },
                    // The workout is done, so there is nothing to start.
                    start: RaceStarts(workout: {}, cardio: {}))
            }
            .padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
