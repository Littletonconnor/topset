import Contracts
import DesignSystem
import SwiftUI

/// The land with no race on it: a notification can open before the sync that
/// brings its result, and an older kind of challenge has only its words.
struct RaceResultMissing: View {
    let older: ChallengeResultRecord?

    /// How far down the page the words reach.
    @State private var wordsBottom: CGFloat = 0

    var body: some View {
        TrailValley(walkers: [], me: nil, light: .dusk, covered: 0, words: wordsBottom) { _, _ in EmptyView() }
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                RaceTitle(
                    older.map { ChallengeText.outcome($0) } ?? String(localized: "Result on its way"),
                    detail: older.map(ChallengeText.what) ?? String(localized: "It shows here once Topset syncs."),
                    bottom: $wordsBottom)
            }
    }
}
