import Contracts
import DesignSystem
import SwiftUI

/// Every friend as a row of faces, whoever trained last first, each with how
/// much of their own week is done. A face opens that friend's page.
struct FriendFaces: View {
    let week: FriendsWeek

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s3) {
                ForEach(week.friends) { item in
                    NavigationLink(value: FriendPageRoute(friendID: item.id)) { person(item) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Space.s4)
        }
        .scrollIndicators(.hidden)
        // The row runs to the screen's edges, so a longer one is seen to go on.
        .padding(.horizontal, -Space.s4)
    }

    private func person(_ item: FriendNews) -> some View {
        VStack(spacing: Space.s1) {
            FriendFace(id: item.id, name: item.friend.displayName, size: 52, color: week.colors[item.id])
            Text(verbatim: item.name).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
            if let count = week.bar(of: item.id)?.count {
                Text(verbatim: count).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
        .maxLines(1)
        .frame(minWidth: 64)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
