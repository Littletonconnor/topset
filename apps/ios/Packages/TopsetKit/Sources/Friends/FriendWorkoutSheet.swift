import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One friend's workout, said once: them doing it, who and what, the best set
/// of the day on its bar, and Challenge. The other lifts wait behind a row, and the friend's
/// own page is one tap away.
struct FriendWorkoutSheet: View {
    /// The workout as it was when tapped; the stored copy, once synced again, replaces it.
    let workout: FriendWorkoutRecord
    let week: FriendsWeek
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @State private var showsLifts = false
    @State private var racing = false

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let shown = tab.latest.first { $0.id == workout.id } ?? workout
        let name = FriendsText.firstName(shown.displayName)
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s5) {
                    FriendWorkoutHeader(shown: shown, color: week.colors[shown.athleteID])
                    Group {
                        if let news = news(shown), let lift = news.lift {
                            FriendBestLift(lift: lift)
                            others(shown.lifts.filter { $0 != lift })
                        }
                    }
                    .padding(.horizontal, Space.s4)
                }
                .padding(.bottom, Space.s6)
            }
            // The picture runs up behind the close and page buttons, to the sheet's own corners.
            .ignoresSafeArea(edges: typeSize.isAccessibilitySize ? [] : .top)
            .scrollEdgeEffectHidden(for: .top)
            .background(Palette.bg)
            .safeAreaInset(edge: .bottom, spacing: 0) { dock(name: name) }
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

    private func dock(name: String) -> some View {
        SecondaryButton("Challenge \(name)", systemImage: "flag.checkered") { racing = true }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s3)
            .padding(.bottom, Space.s2)
            .frame(maxWidth: .infinity)
            // Solid, so the lifts scroll away behind it and never through the words.
            .background(Palette.bg)
            .overlay(alignment: .top) { Divider() }
    }
}
