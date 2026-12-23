import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One friend's workout, said once: them doing it, who and what, the best set
/// of the day on its bar, and one big Cheer. The other lifts wait behind a row, and the friend's
/// own page is one tap away.
struct FriendWorkoutSheet: View {
    /// The workout as it was when tapped; the stored copy, once cheered, replaces it.
    let workout: FriendWorkoutRecord
    let week: FriendsWeek
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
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
                    FriendWorkoutHeader(shown: shown, color: week.colors[shown.athleteID])
                    if let news = news(shown), let lift = news.lift {
                        FriendBestLift(lift: lift)
                        others(shown.lifts.filter { $0 != lift })
                    }
                    // In the largest text the dock keeps only Cheer, so the workout stays in view.
                    if typeSize.isAccessibilitySize { after(name: name) }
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
            if !typeSize.isAccessibilitySize { after(name: name) }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    /// Where a cheer goes, and Race.
    @ViewBuilder
    private func after(name: String) -> some View {
        Text("It shows up when \(name) starts the next workout, walk or run.")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
        SecondaryButton("Race \(name)", systemImage: "flag.checkered") { racing = true }
    }

    private func cheer(_ shown: FriendWorkoutRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        cheers += 1
        FriendsBook(context: context).toggleCheer(
            shown, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}
