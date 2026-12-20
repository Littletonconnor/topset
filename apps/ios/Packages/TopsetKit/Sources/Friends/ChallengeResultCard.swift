import Contracts
import DesignSystem
import Store
import SwiftUI

/// A challenge that just ended, shown once at the top of the Friends tab:
/// who won, everyone's score, the trophy it earned, and Rematch for a week or
/// a duel. Done puts it away; it stays in Past challenges.
struct ChallengeResultCard: View {
    let result: ChallengeResultRecord
    let onRematch: (() -> Void)?
    let onDone: () -> Void

    var body: some View {
        Card(.hero) {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: ChallengeText.outcome(result))
                        .font(.topsetTitle2)
                        .foregroundStyle(Palette.ink)
                    Text(verbatim: subtitle)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
                VStack(spacing: Space.s2) {
                    ForEach(result.members) { member in row(member) }
                }
                ForEach(result.trophies, id: \.self) { trophy in
                    Label(ChallengeText.trophyName(trophy), systemImage: ChallengeText.trophySymbol(trophy))
                        .font(.topsetCallout)
                        .foregroundStyle(Palette.ink)
                }
                HStack(spacing: Space.s2) {
                    CardButton("Done", onRematch == nil ? .filled : .gray, action: onDone)
                    if let onRematch {
                        CardButton("Rematch", systemImage: "arrow.triangle.2.circlepath", action: onRematch)
                    }
                }
            }
        }
    }

    private var subtitle: String {
        let what = result.kind == .duel ? ChallengeText.title(.duel, exerciseID: result.exerciseID) : nil
        let days = "\(FriendsText.day(result.from)) to \(FriendsText.day(result.to))"
        return [what, days].compactMap { $0 }.joined(separator: " · ")
    }

    private func row(_ member: ResultMemberRecord) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(name: member.displayName, me: member.me, size: 32)
            Text(verbatim: member.me ? "You" : member.displayName)
                .font(member.outcome == .won ? .topsetHeadline : .topsetBody)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
            Spacer(minLength: Space.s2)
            Text(verbatim: ChallengeText.resultScore(member, kind: result.kind))
                .font(.topsetFootnote)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}
