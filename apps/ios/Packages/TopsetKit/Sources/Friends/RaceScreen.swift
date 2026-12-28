import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A challenge that is on: its page with the menu to end or leave it. The faces
/// set off from the start once it is open. If its result comes in meanwhile, that opens over it.
struct RaceScreen: View {
    let raceID: String
    let sync: SyncService
    /// Opens Cardio.
    let onTrackRun: () -> Void
    /// Starts today's workout.
    let onStartWorkout: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var race: Race?
    @State private var ending = false
    @State private var revealing: RaceResultRoute?
    /// The faces move to where they are once the page is open.
    @State private var ready = false

    var body: some View {
        Group {
            if let race {
                RacePage(
                    race: race, ready: ready, theirs: theirLift(race),
                    start: RaceStarts(workout: onStartWorkout, cardio: onTrackRun)
                ) {
                    RaceText.refusal(await sync.playChallenge(raceID, $0))
                } count: {
                    count($0)
                }
            } else {
                Color.clear
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu {
                    if leaves {
                        Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                            ending = true
                        }
                        .tint(Palette.alert)
                    } else {
                        // The app's blue tint would colour the symbol beside the red words.
                        Button("End challenge", systemImage: "xmark", role: .destructive) { ending = true }
                            .tint(Palette.alert)
                    }
                }
            }
        }
        .confirmationDialog(
            leaves ? "Leave this challenge?" : "End this challenge?", isPresented: $ending,
            titleVisibility: .visible
        ) {
            Button(leaves ? "Leave" : "End challenge", role: .destructive, action: end)
        } message: {
            if leaves {
                Text("It goes on without you.")
            } else if race?.several == true {
                Text("Nobody has said yes yet, so it ends for everyone.")
            } else {
                Text("It ends for both of you with no winner.")
            }
        }
        .fullScreenCover(item: $revealing, onDismiss: { dismiss() }) { route in
            RaceResultScreen(resultID: route.id, sync: sync)
        }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            ready = true
        }
    }

    /// With several friends in it, the lifter's going doesn't end it once another has said yes.
    private var leaves: Bool { race.map { $0.several && $0.others.contains(where: \.isIn) } ?? false }

    private func read() {
        // The page under a result keeps the challenge as it last was.
        guard let state = states.first, revealing == nil else { return }
        if race != nil, let result = state.challenges.past.first(where: { $0.challengeID == raceID }) {
            revealing = RaceResultRoute(id: result.id)
            return
        }
        let week = FriendsWeek(
            tab: state.tab, own: OwnWeek.read(in: context, for: state.challenges), monday: FriendsWeek.monday())
        race = (state.challenges.running + state.challenges.invites).first { $0.id == raceID }
            .flatMap { Race($0, week: week) }
    }

    private func theirLift(_ race: Race) -> FriendLiftRoute? {
        guard race.kind == .lift, race.more.isEmpty, let id = race.exerciseID, let tab = states.first?.tab,
            tab.friends(training: id).contains(where: { $0.athleteID == race.friend.id })
        else { return nil }
        return FriendLiftRoute(exerciseID: id, friendID: race.friend.id)
    }

    /// Shows at once, and is sent when there is a connection.
    private func count(_ go: ChallengeGo) -> () -> Void {
        let book = ChallengesBook(context: context)
        let was = book.count(go, in: raceID)
        sync.schedule()
        return {
            book.undo(was)
            sync.schedule()
        }
    }

    private func end() {
        let book = ChallengesBook(context: context)
        // The server ends one with several friends once nobody is left in it.
        if race?.several == true { book.leave(raceID) } else { book.pause(raceID) }
        sync.schedule()
        dismiss()
    }
}
