import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A race that is on: two bars, each as long as that person's own plan, or
/// two faces on the trail. The title says where the lifter stands.
struct RaceScreen: View {
    let raceID: String
    let sync: SyncService
    /// Opens Run or walk.
    let onTrackRun: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @State private var race: Race?
    @State private var ending = false
    /// The plates go on and the faces walk out once the page is open.
    @State private var ready = false

    var body: some View {
        ScrollView {
            if let race {
                VStack(alignment: .leading, spacing: Space.s4) {
                    title(race)
                    switch race.kind {
                    case .workouts:
                        bar(race.me)
                        bar(race.friend)
                        note("Each bar is that person’s own plan. Fullest on Sunday wins, and two full bars is a tie.")
                    case .distance:
                        trail(race)
                        note("Walks and runs count the same. Furthest on Sunday wins.")
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu {
                    Button("Call it off", systemImage: "xmark", role: .destructive) { ending = true }
                }
            }
        }
        .confirmationDialog("Call off this race?", isPresented: $ending, titleVisibility: .visible) {
            Button("Call it off", role: .destructive, action: end)
        } message: {
            Text("It ends for both of you with no winner.")
        }
        .safeAreaBar(edge: .bottom) {
            if race?.kind == .distance {
                PrimaryButton("Start a walk or run", systemImage: "figure.walk", action: onTrackRun)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .refreshable { await sync.syncNow() }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            ready = true
        }
    }

    private func read() {
        guard let state = states.first else { return }
        let week = FriendsWeek(tab: state.tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
        race = (state.challenges.running + state.challenges.invites).first { $0.id == raceID }
            .flatMap { Race($0, week: week) }
    }

    private func title(_ race: Race) -> some View {
        let today = LocalDate.string(for: .now)
        let time = RaceText.timing(race, today: today)
        return VStack(alignment: .leading, spacing: Space.s1) {
            Text("\(RaceText.name(race.kind)) with \(race.friend.firstName) · \(time)")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            Text(verbatim: RaceText.headline(race)).font(.topsetTitle1).foregroundStyle(Palette.ink)
        }
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1)
    }

    private func bar(_ side: Race.Side) -> some View {
        // In the largest text the count stands over the bar, never on its plates.
        let isLarge = typeSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                RaceFace(side: side, size: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: side.me ? String(localized: "You") : side.firstName)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    if isLarge {
                        Text("\(side.done) of \(side.planned)").font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    }
                }
            }
            .padding([.horizontal, .top], Space.s4)
            LoadedBar(plates: side.arriving(ready).plates, planned: side.planned, leading: isLarge ? 12 : 100)
                .frame(height: 156)
                .overlay(alignment: .leading) {
                    if !isLarge { count(side) }
                }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            side.me
                ? Text("You, \(side.done) of \(side.planned) workouts")
                : Text("\(side.firstName), \(side.done) of \(side.planned) workouts"))
    }

    private func count(_ side: Race.Side) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "\(side.done)").numberStyle(.xl).foregroundStyle(Palette.ink)
            Text("of \(side.planned)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .inFixedShape()
        .padding(.leading, Space.s4)
    }

    private func trail(_ race: Race) -> some View {
        let sides = [race.me, race.friend]
        return VStack(spacing: 0) {
            RacePicture(kind: .distance, sides: sides.map { $0.arriving(ready) }, faceSize: 48).frame(height: 240)
            RaceDistances(sides: sides, details: [:]).padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func end() {
        ChallengesBook(context: context).pause(raceID)
        sync.schedule()
        dismiss()
    }
}

/// How far each of the two has been, side by side, or one under the other in the largest text.
struct RaceDistances: View {
    let sides: [Race.Side]
    /// A line under someone's name, by their id: "First win".
    let details: [String: String]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s4))
        layout {
            ForEach(sides) { side in
                HStack(spacing: Space.s3) {
                    RaceFace(side: side)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: FriendsText.distance(side.metres)).numberStyle(.md).foregroundStyle(Palette.ink)
                        Text(verbatim: line(side)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func line(_ side: Race.Side) -> String {
        [side.me ? String(localized: "You") : side.firstName, details[side.id]].compactMap { $0 }
            .joined(separator: ", ")
    }
}
