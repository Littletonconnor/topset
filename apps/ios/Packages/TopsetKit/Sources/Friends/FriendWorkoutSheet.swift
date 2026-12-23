import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One friend's workout, said once: who and what, the best set of the day,
/// and one big Cheer. The other lifts wait behind a row, and the friend's
/// own page is one tap away.
struct FriendWorkoutSheet: View {
    /// The workout as it was when tapped; the stored copy, once cheered, replaces it.
    let workout: FriendWorkoutRecord
    let week: FriendsWeek
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var showsLifts = false
    @State private var racing = false
    @State private var cheers = 0

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let shown = tab.latest.first { $0.id == workout.id } ?? workout
        let name = FriendsText.firstName(shown.displayName)
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s5) {
                    header(shown)
                    if let news = news(shown), let lift = news.lift {
                        best(lift)
                        others(shown.lifts.filter { $0 != lift })
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) { dock(shown, name: name) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink(value: FriendPageRoute(friendID: shown.athleteID)) {
                        Label("\(name)’s page", systemImage: "person.crop.circle")
                    }
                }
            }
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
        }
        .sheet(isPresented: $racing) {
            RaceStartSheet(
                start: RaceStart(friendID: shown.athleteID, kind: shown.metres == nil ? .workouts : .distance),
                sync: sync)
        }
        .cue(.lightTap, trigger: cheers)
    }

    private func news(_ shown: FriendWorkoutRecord) -> FriendNews? {
        tab.people.first { $0.athleteID == shown.athleteID }.map { FriendNews(friend: $0, workout: shown) }
    }

    private func header(_ shown: FriendWorkoutRecord) -> some View {
        VStack(spacing: Space.s2) {
            FriendFace(
                id: shown.athleteID, name: shown.displayName, size: 96, color: week.colors[shown.athleteID])
            Text(verbatim: FriendNews.headline(shown))
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(verbatim: FriendsText.meta(minutes: shown.minutes, localDate: shown.localDate))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .combine)
    }

    private func best(_ lift: FriendLiftRecord) -> some View {
        Card {
            HStack(spacing: Space.s4) {
                ExerciseIcon(lift.exerciseID, size: 64)
                VStack(alignment: .leading, spacing: Space.s1) {
                    if lift.newBest { NewBestMark() }
                    Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let top = lift.topSet {
                        Text(verbatim: FriendsText.topSet(top)).numberStyle(.md).foregroundStyle(Palette.ink)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private func others(_ lifts: [FriendLiftRecord]) -> some View {
        if !lifts.isEmpty {
            VStack(spacing: 0) {
                Button {
                    Motion.animate(.layout) { showsLifts.toggle() }
                } label: {
                    HStack(spacing: Space.s3) {
                        RowIcon("dumbbell")
                        Text(lifts.count == 1 ? "1 other lift" : "\(lifts.count) other lifts")
                            .font(.topsetBody)
                            .foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        Chevron().rotationEffect(.degrees(showsLifts ? 90 : 0))
                    }
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: 56)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                if showsLifts {
                    ForEach(lifts, id: \.exerciseID) { FriendLiftRow(lift: $0) }
                        .padding(.bottom, Space.s2)
                }
            }
            .cardSurface()
        }
    }

    private func dock(_ shown: FriendWorkoutRecord, name: String) -> some View {
        VStack(spacing: Space.s2) {
            if shown.cheered {
                Label("You cheered", systemImage: "checkmark")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: HitTarget.button)
            } else {
                PrimaryButton(String(localized: "Cheer \(name)"), systemImage: "hands.clap", detail: nil) {
                    cheer(shown)
                }
            }
            Text("It shows up when \(name) starts the next workout, walk or run.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            SecondaryButton("Race \(name)", systemImage: "flag.checkered") { racing = true }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private func cheer(_ shown: FriendWorkoutRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        cheers += 1
        FriendsBook(context: context).toggleCheer(
            shown, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}
