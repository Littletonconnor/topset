import Contracts
import DesignSystem
import Store
import SwiftUI

/// Challenges on Friends, always there once you have a friend.
/// Running ones show the score and a small graphic, invites wait for an
/// answer, and Start opens the start sheet. With nothing running, a lifter
/// who has never played reads what a challenge is; one who has sees a
/// single Start a challenge row.
struct FriendsChallengesSection: View {
    /// Rows on the tab before "All N challenges".
    static let shown = 3

    let challenges: ChallengesRecord
    /// Monthly groups, listed with the challenges.
    let groups: ClubsRecord
    let today: String
    let sync: SyncService
    let onStart: () -> Void
    let onAccept: (ChallengeRecord) -> Void
    let onDecline: (ChallengeRecord) -> Void
    /// The invite being accepted, whose button waits for the server.
    let accepting: String?

    private var hasPlayed: Bool { !challenges.past.isEmpty || !challenges.trophies.isEmpty }

    var body: some View {
        let all = ChallengeItem.ordered(challenges, groups)
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Challenges")
                Spacer()
                if !all.isEmpty {
                    Button("Start", action: onStart).font(.topsetBody)
                }
            }
            if all.isEmpty {
                if hasPlayed { startRow } else { ChallengesIntroCard(onStart: onStart) }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(all.prefix(Self.shown).enumerated()), id: \.element.id) { index, item in
                        if index > 0 { Divider().padding(.leading, 68) }
                        ChallengeItemRow(
                            item: item, today: today, accepting: accepting, onAccept: onAccept,
                            onDecline: onDecline, atGroupLimit: ClubText.atLimit(groups), sync: sync)
                    }
                    if all.count > Self.shown {
                        Divider().padding(.leading, Space.s4)
                        SeeAllRow(title: String(localized: "All \(all.count) challenges"), route: ChallengesListRoute())
                    }
                }
                .cardSurface()
            }
        }
    }

    private var startRow: some View {
        Button(action: onStart) {
            HStack(spacing: Space.s3) {
                Image(systemName: "plus")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.accent)
                    .frame(width: 40, height: 40)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Start a challenge").font(.topsetBody).foregroundStyle(Palette.ink)
                    Text("A duel with one friend, or a group").font(.topsetFootnote).foregroundStyle(Palette.ink2)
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

/// For a lifter who has never played: the four lifting kinds stacked, each
/// with how you win, one sentence on why anyone can win, and Start a challenge.
struct ChallengesIntroCard: View {
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(ChallengeGuide.lifting.enumerated()), id: \.element) { index, kind in
                if index > 0 { Divider().padding(.leading, 68) }
                HStack(spacing: Space.s3) {
                    ChallengeGlyph(kind: kind)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: ChallengeText.kindName(kind)).font(.topsetBody).foregroundStyle(Palette.ink)
                        Text(verbatim: ChallengeGuide.short(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Space.s4)
                .frame(minHeight: 60)
                .accessibilityElement(children: .combine)
            }
            Divider().padding(.leading, Space.s4)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(
                    "A friendly game on your own plans. Everyone is measured against themselves, so a beginner can beat an elite lifter."
                )
                .font(.topsetCallout.weight(.regular))
                .foregroundStyle(Palette.ink2)
                CardButton("Start a challenge", action: onStart)
            }
            .padding(Space.s4)
        }
        .cardSurface()
    }
}

/// A running challenge's page, pushed from Friends.
struct ChallengeRoute: Hashable {
    let challengeID: String
}

/// Every challenge, pushed from "All N challenges".
struct ChallengesListRoute: Hashable {}
