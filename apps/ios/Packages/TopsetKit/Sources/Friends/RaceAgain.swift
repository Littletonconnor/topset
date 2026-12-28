import Contracts
import DesignSystem
import Store
import SwiftUI

/// The same challenge again from today with whoever is still a friend, one tap; once sent, that it is.
struct RaceAgain: View {
    let result: RaceResult
    let friends: [Race.Side]
    let sync: SyncService
    /// White over the land.
    let ink: Color
    /// Kept by the page, so the cup and the picture after it agree.
    @Binding var isSent: Bool

    @State private var isSending = false
    @State private var refusal: String?

    var body: some View {
        if isSent {
            Label(RaceResult.sent(friends), systemImage: "checkmark")
                .font(.topsetHeadline)
                .foregroundStyle(ink)
                .frame(minHeight: HitTarget.button)
        } else {
            VStack(spacing: Space.s2) {
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(ink).multilineTextAlignment(.center)
                }
                PrimaryButton(RaceResult.again(friends, of: result.others), detail: nil, action: send)
                    .working(isSending)
            }
        }
    }

    private func send() {
        isSending = true
        var spec = ChallengeSpecRecord(
            result.kind, aim: result.game.aim, friends: friends.map(\.id), dates: result.again)
        // A rematch is the same people; without someone it is a new challenge.
        spec.rematchOf = friends.count == result.others.count ? result.challengeID : nil
        spec.headStart = result.hadHeadStart
        spec.playingFor = result.playingFor
        Task { [spec] in
            refusal = RaceText.refusal(await sync.startChallenge(spec))
            isSending = false
            isSent = refusal == nil
        }
    }
}
