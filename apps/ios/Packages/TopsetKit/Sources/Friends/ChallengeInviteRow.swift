import Contracts
import DesignSystem
import SwiftUI

/// An invite waiting on the reader: who asked and what, Accept and Not now.
/// The first time the reader meets a kind, its three steps sit inside, so
/// they know what they are joining.
struct ChallengeInviteRow: View {
    let challenge: ChallengeRecord
    let accepting: String?
    /// Accept is the page's one solid blue button; on every other row it is tinted.
    let leads: Bool
    let onAccept: (ChallengeRecord) -> Void
    let onDecline: (ChallengeRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: ChallengeText.invite(challenge)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: ChallengeGuide.line(challenge.kind))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            if ChallengeGuide.isNew(challenge.kind) {
                ChallengeHowItWorks(kind: challenge.kind)
            }
            ButtonPair {
                CardButton("Not now", .gray) { onDecline(challenge) }
                CardButton(accepting == challenge.id ? "Joining" : "Accept", leads ? .filled : .tinted) {
                    onAccept(challenge)
                }
                .disabled(accepting == challenge.id)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
