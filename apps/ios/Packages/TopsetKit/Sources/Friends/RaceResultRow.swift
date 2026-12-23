import Contracts
import DesignSystem
import Store
import SwiftUI

/// A race that just ended, on Today and Friends until it is opened: "Your
/// race with Jo is in". Who won waits for the page.
struct RaceResultRow: View {
    let result: ChallengeResultRecord
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Space.s3) {
                RowIcon("flag.checkered")
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: ChallengeArrival.title(result)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("See how it went").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
