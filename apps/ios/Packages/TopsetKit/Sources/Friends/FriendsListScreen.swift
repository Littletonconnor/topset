import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Every friend in one list, whoever trained last first, each with their own
/// bar and opening their week. Friends shows the first few and links here, so
/// that screen stays short with many friends.
struct FriendsListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var own = OwnWeek()

    var body: some View {
        let tab = states.first?.tab ?? .empty
        ScrollView {
            FriendNewsSection(
                tab: tab,
                week: FriendsWeek(
                    tab: tab, own: own, monday: FriendsWeek.monday(), sharesDays: states.first?.sharing.days ?? true),
                everyone: true, sync: sync
            )
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("All friends")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { own = OwnWeek.read(in: context) }
    }
}

/// A friend's face, name and this week, with a plate for each day done, as a plain list row.
struct FriendListRow: View {
    let person: FriendRecord
    let color: PlateColor?

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.athleteID, name: person.displayName, color: color)
            SideBySide {
                Text(verbatim: person.displayName)
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
            } trailing: {
                if let week = person.week, let days = FriendsText.week(week) {
                    VStack(alignment: .trailing, spacing: Space.s1) {
                        PlateCount(done: week.trained, planned: week.planned, color: color ?? .red)
                        Text(verbatim: days)
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }
}

/// The whole list, pushed from "All friends" on the tab.
struct FriendsListRoute: Hashable {}

/// One lift's whole board, pushed from "See all" on its Strength card.
struct StrengthBoardRoute: Hashable {
    let exerciseID: String
}

/// The "See all" row closing a shortened card: a label, a count and a chevron.
struct SeeAllRow<Route: Hashable>: View {
    let title: String
    let route: Route

    var body: some View {
        NavigationLink(value: route) {
            HStack {
                Text(verbatim: title)
                    .font(.topsetBody)
                    .foregroundStyle(.tint)
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
