import Contracts
import DesignSystem
import SwiftUI

/// Every friend in one list, by name, each with this week's days and opening
/// their page. Friends shows the first few and links here, so the
/// tab stays short with many friends.
struct FriendsListScreen: View {
    let people: [FriendRecord]

    private var friends: [FriendRecord] {
        people.filter { !$0.me }.sorted { $0.displayName.localizedCompare($1.displayName) == .orderedAscending }
    }

    var body: some View {
        List(friends) { person in
            NavigationLink(value: FriendPageRoute(friendID: person.athleteID)) {
                FriendListRow(person: person)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("All friends")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A friend's face, name and this week, as a plain list row.
struct FriendListRow: View {
    let person: FriendRecord

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.athleteID, name: person.displayName, size: 32)
            SideBySide {
                Text(verbatim: person.displayName)
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(1)
            } trailing: {
                if let week = FriendsText.week(person.week) {
                    Text(verbatim: week)
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
        .frame(minHeight: HitTarget.min)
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
