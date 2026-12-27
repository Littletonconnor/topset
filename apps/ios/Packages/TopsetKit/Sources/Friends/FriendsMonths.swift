import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends' history on the Friends screen: every friend, whoever trained last first: their newest workout, and a dot
/// for each one in the last three months. A row opens that friend's page.
struct FriendsMonths: View {
    let week: FriendsWeek
    /// Each friend's dots by athlete id, counted when the tab is read rather than on every draw.
    let dots: [String: DotWeeks]

    var body: some View {
        TitledSection("Friends’ history") {
            Text("Last 3 months. A dot is a workout.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.top, -Space.s2)
            VStack(spacing: 0) {
                ForEach(week.friends) { news in
                    if news.id != week.friends.first?.id { Divider().padding(.leading, 72) }
                    NavigationLink(value: FriendPageRoute(friendID: news.id)) { row(news) }
                        .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }

    private func row(_ news: FriendNews) -> some View {
        let theirs = dots[news.id]
        let line = FriendsText.newest(news)
        return HStack(spacing: Space.s3) {
            FriendFace(id: news.id, name: news.friend.displayName, size: 44, color: week.colors[news.id])
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: news.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
                    // Two lines, so the dots beside it never cut off the day.
                    if let line {
                        Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
                    }
                }
            } trailing: {
                if let theirs { WorkoutDots(weeks: theirs, color: week.colors[news.id] ?? .red) }
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [news.name, line].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityValue(
            Text(verbatim: theirs.map { String(localized: "\(FriendsText.workouts($0.total)) in 3 months") } ?? ""))
    }
}
