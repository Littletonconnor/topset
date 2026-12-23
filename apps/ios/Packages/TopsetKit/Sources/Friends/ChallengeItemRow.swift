import Contracts
import DesignSystem
import Store
import SwiftUI

/// One entry of the list of challenges, wherever it shows (Today, Friends,
/// All challenges): an invite that needs the reader with Accept and Not now,
/// or a row that opens the challenge or the monthly group.
struct ChallengeItemRow: View {
    let item: ChallengeItem
    let today: String
    /// The challenge invite being accepted, whose button waits for the server.
    let accepting: String?
    let onAccept: (ChallengeRecord) -> Void
    let onDecline: (ChallengeRecord) -> Void
    /// The lifter is in as many monthly groups as allowed.
    let atGroupLimit: Bool
    /// An invite's Accept is the page's one solid blue button.
    let leads: Bool
    let sync: SyncService

    var body: some View {
        switch item {
        case .challenge(let challenge):
            if ChallengeRowText.group(challenge) == .needsYou {
                ChallengeInviteRow(
                    challenge: challenge, accepting: accepting, leads: leads, onAccept: onAccept,
                    onDecline: onDecline)
            } else {
                NavigationLink(value: ChallengeRoute(challengeID: challenge.id)) {
                    HStack {
                        ChallengeRow(challenge: challenge, today: today)
                        Chevron().padding(.trailing, Space.s4)
                    }
                }
                .buttonStyle(.plain)
            }
        case .monthly(let group):
            if group.state == .invited {
                MonthlyGroupInviteRow(group: group, atLimit: atGroupLimit, leads: leads, sync: sync)
            } else {
                NavigationLink(value: ClubRoute(clubID: group.id)) {
                    HStack {
                        MonthlyGroupRow(group: group)
                        Chevron().padding(.trailing, Space.s4)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// A monthly group as a row, the same shape as a challenge's: the repeat
/// glyph, its name, the month so far, and the month's bar.
struct MonthlyGroupRow: View {
    let group: ClubRecord

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            MonthlyGroupGlyph()
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: group.name).font(.topsetBody).foregroundStyle(Palette.ink).maxLines(2)
                Text(verbatim: ClubText.rowLine(group))
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .maxLines(1)
            }
            Spacer(minLength: Space.s2)
            if !typeSize.isAccessibilitySize {
                ClubBar(fill: ClubText.fill(group)).frame(width: 48).accessibilityHidden(true)
            }
        }
        .padding(.leading, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}

/// An invite to a monthly group: who asked, who's in, Accept and Not now. At
/// the limit, Accept gives way to the reason; Not now still works.
struct MonthlyGroupInviteRow: View {
    let group: ClubRecord
    let atLimit: Bool
    let leads: Bool
    let sync: SyncService

    @State private var answering = false
    @State private var refusal: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            NavigationLink(value: ClubRoute(clubID: group.id)) {
                HStack(spacing: Space.s3) {
                    MonthlyGroupGlyph()
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "\(group.name) · \(ChallengeText.kindName(.milesGoal))")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: ClubText.rowLine(group))
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if atLimit {
                Text("You're in 3 monthly groups. Leave one to accept; the invite waits.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let refusal {
                Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            ButtonPair {
                CardButton("Not now", .gray) { answer(join: false) }
                if !atLimit {
                    CardButton(answering ? "Joining" : "Accept", leads ? .filled : .tinted) { answer(join: true) }
                }
            }
            .disabled(answering)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func answer(join: Bool) {
        answering = true
        Task {
            let outcome: SyncService.StepAnswer
            if join {
                outcome = await sync.joinClub(group.id)
            } else {
                outcome = await sync.declineClub(group.id)
            }
            answering = false
            refusal = ClubSteps.problem(outcome)
        }
    }
}

/// The repeat glyph on a rounded tile: a challenge that starts again each month.
struct MonthlyGroupGlyph: View {
    var body: some View {
        Image(systemName: "repeat")
            .font(.topsetBody)
            .inFixedShape()
            .foregroundStyle(Palette.accent)
            .frame(width: 40, height: 40)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            .accessibilityHidden(true)
    }
}
