import Contracts
import DesignSystem
import Store
import SwiftUI

/// A challenge that just ended, at the top of Friends and Challenges until
/// its page is opened: "Your workouts duel with Alex is in". The outcome waits
/// for the page, which plays the days in and lands who won.
struct ChallengeResultCard: View {
    let result: ChallengeResultRecord
    /// False when something above it already holds the page's solid blue button.
    var leads = true
    let onOpen: () -> Void

    var body: some View {
        Card(.hero) {
            VStack(alignment: .leading, spacing: Space.s4) {
                HStack(spacing: Space.s3) {
                    Image(systemName: "flag.checkered")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .frame(width: 40, height: 40)
                        .background(Palette.track, in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: ChallengeArrival.title(result))
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: "\(FriendsText.day(result.from)) to \(FriendsText.day(result.to))")
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                }
                CardButton("See how it went", leads ? .filled : .tinted, action: onOpen)
            }
        }
    }
}
