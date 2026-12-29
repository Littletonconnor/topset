import Contracts
import DesignSystem
import SwiftUI

/// The way into the leaderboard on Today and Friends, one line tall and gold: the cup the lifter has won most, in front
/// of the plate. Before they have one it is whoever leads'; before anyone does, someone doing the lift the page opens on,
/// or the first cup there is to win.
struct LeaderboardStrip: View {
    let leaders: Leaders

    var body: some View {
        NavigationLink(value: LeaderboardRoute()) {
            GoldCard("Leaderboard", detail: standing, picture: picture)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    /// How the lifter stands on what it opens on.
    private var standing: String {
        leaders.opensOnRecords
            ? RecordText.headline(leaders.records)
            : LeaderGap(leaders.trophies).map { LeaderText.trophies($0) } ?? ""
    }

    private var picture: GoldCard.Picture {
        if let record = leaders.openingRecord { return .lift(record.picture) }
        let trophy = leaders.me?.trophies.first ?? leaders.trophies.first?.person.trophies.first
        return .cup(trophy?.kind.mark ?? .open)
    }
}
