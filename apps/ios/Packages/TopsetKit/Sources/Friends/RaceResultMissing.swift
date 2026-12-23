import Contracts
import DesignSystem
import SwiftUI

/// The land with no race on it: a notification can open before the sync that
/// brings its result, and an older kind of challenge has only its words.
struct RaceResultMissing: View {
    let older: ChallengeResultRecord?

    var body: some View {
        TrailValley(walkers: [], me: nil, light: .dusk, covered: 0) { _, _ in EmptyView() }
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                VStack(spacing: Space.s1) {
                    Text(verbatim: older.map { ChallengeText.outcome($0) } ?? String(localized: "Result on its way"))
                        .font(.topsetLargeTitle)
                    Text(
                        verbatim: older.map(ChallengeText.what) ?? String(localized: "It shows here once Topset syncs.")
                    )
                    .font(.topsetBody)
                }
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.s4)
                .accessibilityElement(children: .combine)
            }
    }
}
