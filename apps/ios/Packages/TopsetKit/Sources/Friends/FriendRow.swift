import Contracts
import DesignSystem
import SwiftUI

/// A friend in a list: their face, name and newest workout. It opens their page.
struct FriendRow: View {
    let news: FriendNews
    let color: PlateColor?

    var body: some View {
        let line = FriendsText.newest(news)
        NavigationLink(value: FriendPageRoute(friendID: news.id)) {
            HStack(spacing: Space.s3) {
                FriendFace(id: news.id, name: news.friend.displayName, size: 44, color: color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: news.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
                    if let line {
                        Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
                    }
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// Friends in one card, a row each, drawn as they scroll into view: a lifter can have a hundred.
struct FriendRows: View {
    let friends: [FriendNews]
    let colors: [String: PlateColor]

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(friends) { news in
                if news.id != friends.first?.id { Divider().padding(.leading, 72) }
                FriendRow(news: news, color: colors[news.id])
            }
        }
        .cardSurface()
    }
}
