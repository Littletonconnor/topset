import Contracts
import DesignSystem
import Store
import SwiftUI

/// Challenges on the Friends tab: invites waiting on an answer, then each
/// running challenge with the reader's score and the days left. A running
/// challenge opens its own page. Nothing shows when there is none.
struct FriendsChallengesSection: View {
    let challenges: ChallengesRecord
    let today: String
    let onAccept: (ChallengeRecord) -> Void
    let onDecline: (ChallengeRecord) -> Void
    /// The invite being accepted, whose button waits for the server.
    let accepting: String?

    var body: some View {
        let all = challenges.invites + challenges.running
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Challenges")
                VStack(spacing: 0) {
                    ForEach(Array(all.enumerated()), id: \.element.id) { index, challenge in
                        if index > 0 { Divider().padding(.leading, Space.s4) }
                        if challenge.state == .invited {
                            invite(challenge)
                        } else {
                            NavigationLink(value: ChallengeRoute(challengeID: challenge.id)) {
                                HStack {
                                    running(challenge)
                                    Chevron().padding(.trailing, Space.s4)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .cardSurface()
            }
        }
    }

    private func heading(_ challenge: ChallengeRecord) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: ChallengeText.title(challenge.kind, exerciseID: challenge.exerciseID))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
            Text(
                verbatim: [
                    ChallengeText.who(challenge.members),
                    ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today),
                ].joined(separator: " · ")
            )
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
        }
    }

    private func running(_ challenge: ChallengeRecord) -> some View {
        HStack(spacing: Space.s3) {
            heading(challenge)
            Spacer(minLength: Space.s2)
            if let mine = challenge.members.first(where: \.me),
                let score = ChallengeText.score(mine, kind: challenge.kind)
            {
                Text(verbatim: score)
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(.leading, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }

    private func invite(_ challenge: ChallengeRecord) -> some View {
        let waitingOnMe = challenge.members.first(where: \.me)?.state == .invited
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: ChallengeText.invite(challenge))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
            Text(verbatim: ChallengeText.kindDetail(challenge.kind))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            if waitingOnMe {
                HStack(spacing: Space.s2) {
                    CardButton("Not now", .gray) { onDecline(challenge) }
                    CardButton("Accept") { onAccept(challenge) }
                        .disabled(accepting == challenge.id)
                }
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A running challenge's page, pushed from the Friends tab.
struct ChallengeRoute: Hashable {
    let challengeID: String
}

/// Past challenges and the reader's trophy case, pushed from the Friends tab.
struct PastChallengesRoute: Hashable {}
