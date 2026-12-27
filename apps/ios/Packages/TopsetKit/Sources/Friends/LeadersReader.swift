import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Hands a leaderboard page the phone's copy, ranked again only when it changes, and reads a fresh one behind it.
struct LeadersReader<Content: View>: View {
    var sync: SyncService?
    @ViewBuilder let content: (Leaders) -> Content

    @Environment(\.practice) private var practice
    @Query private var states: [FriendsState]
    @State private var leaders: Leaders?

    var body: some View {
        Group {
            if let leaders { content(leaders) } else { Color.clear }
        }
        .onChange(of: states.first?.version, initial: true) { leaders = Leaders(states.first) }
        .task {
            guard practice == nil else { return }
            await sync?.refreshLeaderboard()
        }
    }
}

/// Someone on the leaderboard, in their own colour.
struct LeaderFace: View {
    let person: Leaders.Person?
    var size: CGFloat = 38

    var body: some View {
        if let person {
            FriendFace(
                id: person.id, name: person.displayName, me: person.me, size: size, color: person.color)
        }
    }
}
