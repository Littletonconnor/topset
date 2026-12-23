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
        let colors = FriendsWeek.colors(people)
        return List(friends) { person in
            NavigationLink(value: FriendPageRoute(friendID: person.athleteID)) {
                FriendListRow(person: person, color: colors[person.athleteID])
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("All friends")
        .navigationBarTitleDisplayMode(.inline)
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
                    .maxLines(1)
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
