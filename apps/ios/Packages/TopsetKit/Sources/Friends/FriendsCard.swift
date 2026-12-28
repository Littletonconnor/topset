import DesignSystem
import Store
import SwiftUI

/// Friends on Today: whoever just joined from the lifter's link, once; then the closest challenge with both of you in its picture, or a row of faces while
/// none is on, then the way into the leaderboard. A week with every planned workout done adds a row that opens the lifter's full bar.
struct FriendsCard: View {
    let home: FriendsHome
    let sync: SyncService

    /// The full bar's page, open.
    @State private var full: FullBar?
    /// The Monday of the last full bar the lifter opened.
    @AppStorage("friends.fullBar.seen") private var seenFull = ""
    /// Who Today has already said joined.
    @AppStorage("friends.joined.seen") private var seenJoined = ""
    @State private var starting: RaceStart?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if let joined = home.joined(seen: seenJoined) {
                JoinedCard(joined: joined, sharesDays: home.sharesDays, colors: home.week.colors) {
                    starting = joined.start
                    hide(joined)
                } onHide: {
                    hide(joined)
                }
            } else if let race = home.race {
                RaceCard(race: race, today: home.today)
            } else {
                FriendFaces(week: home.week)
            }
            if let leaders = home.leaders { LeaderboardStrip(leaders: leaders) }
            if let full = home.full, full.id != seenFull { fullRow(full) }
        }
        .fullScreenCover(item: $full) { FullBarScreen(full: $0) }
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
        .motion(.layout, value: seenJoined)
    }

    private func hide(_ joined: JoinedFriends) { seenJoined = joined.seenNow }

    private func fullRow(_ bar: FullBar) -> some View {
        Button {
            seenFull = bar.id
            full = bar
        } label: {
            HStack(spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("You filled your bar").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("Every workout you planned this week is done")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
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
        .cardSurface()
    }
}
