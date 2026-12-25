import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A challenge that is on: everyone on one mountain, a line each from the
/// same start, or their faces on the trail. The title says where the lifter stands.
struct RaceScreen: View {
    let raceID: String
    let sync: SyncService
    /// Opens Cardio.
    let onTrackRun: () -> Void
    /// Starts today's workout.
    let onStartWorkout: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.liveBarShown) private var liveBarShown
    @Query private var states: [FriendsState]
    @State private var race: Race?
    @State private var ending = false
    /// The faces move to where they are once the page is open.
    @State private var ready = false

    var body: some View {
        Group {
            switch race?.kind {
            case .workouts: if let race { ClimbPage(race: race, ready: ready, onStart: onStartWorkout) }
            case .lift: if let race { page(race) { LiftRacePage(race: race, ready: ready, theirs: theirLift(race)) } }
            case .distance, .minutes: if let race { page(race) { trail(race) } }
            case nil: Color.clear
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(race?.kind == .workouts ? .hidden : .automatic, for: .tabBar)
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
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            ready = true
        }
    }

    /// With several friends in it, the lifter's going doesn't end it.
    private var leaves: Bool { race?.several == true && race?.stage == .on }

    private func read() {
        guard let state = states.first else { return }
        let week = FriendsWeek(
            tab: state.tab, own: OwnWeek.read(in: context, for: state.challenges), monday: FriendsWeek.monday())
        race = (state.challenges.running + state.challenges.invites).first { $0.id == raceID }
            .flatMap { Race($0, week: week) }
    }

    private func theirLift(_ race: Race) -> FriendLiftRoute? {
        guard race.more.isEmpty, let id = race.exerciseID, let tab = states.first?.tab,
            tab.friends(training: id).contains(where: { $0.athleteID == race.friend.id })
        else { return nil }
        return FriendLiftRoute(exerciseID: id, friendID: race.friend.id)
    }

    private func page(_ race: Race, @ViewBuilder content: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                RaceTitle(race: race)
                content()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .refreshable { await sync.syncNow() }
        .safeAreaBar(edge: .bottom) {
            if !liveBarShown {
                Group {
                    switch race.kind {
                    case .distance:
                        PrimaryButton("Start a walk or run", systemImage: "figure.walk", action: onTrackRun)
                    case .minutes:
                        PrimaryButton("Start cardio", systemImage: "figure.mixed.cardio", action: onTrackRun)
                    case .workouts, .lift:
                        PrimaryButton("Start workout", systemImage: "play.fill", action: onStartWorkout)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
    }

    private func trail(_ race: Race) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(spacing: 0) {
                RacePicture(kind: race.kind, sides: race.sides.map { $0.arriving(ready) }, faceSize: 48)
                    .frame(height: 240)
                RacePagePeople(race: race).padding(Space.s4)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            if race.kind == .minutes {
                RaceNote("Every kind of cardio counts. Most minutes at the end wins.")
            } else {
                RaceNote("Walks and runs count the same. Furthest at the end wins.")
            }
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

/// "Bench Press with Riley · 10 days left", then who is winning.
struct RaceTitle: View {
    let race: Race
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        let time = RaceText.timing(race, today: LocalDate.string(for: .now))
        VStack(alignment: alignment, spacing: Space.s1) {
            Text("\(RaceText.name(race)) with \(RaceText.who(race.others)) · \(time)").font(.topsetFootnote)
            Text(verbatim: RaceText.headline(race)).font(.topsetTitle1)
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// How a challenge is won, under its picture.
struct RaceNote: View {
    private let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1)
    }
}
