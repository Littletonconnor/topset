import Contracts
import DesignSystem
import SwiftUI

/// A friend's trophies on their page, on one shelf to swipe along. It shows what they won and how many times, never
/// against whom.
struct TrophyStrip: View {
    let trophies: [TrophyCountRecord]

    /// Wider for larger text, so "champion" never breaks mid-word.
    @ScaledMetric(relativeTo: .footnote) private var width: CGFloat = 92

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s2) {
                ForEach(ordered) { TrophyTile(trophy: $0).frame(width: min(width, 200)) }
            }
            .padding(.horizontal, Space.s3)
            .padding(.vertical, Space.s4)
        }
        .scrollIndicators(.hidden)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// Showing up first, then wins, so it reads the same for everyone.
    private var ordered: [TrophyCountRecord] {
        ChallengeText.trophyOrder.compactMap { kind in trophies.first { $0.kind == kind } }
    }
}
