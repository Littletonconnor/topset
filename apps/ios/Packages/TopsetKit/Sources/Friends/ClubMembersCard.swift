import Contracts
import DesignSystem
import SwiftUI

/// Everyone in a club with this month's distance, run count and last run.
/// You first, then by name. Tap one for their runs this month.
struct ClubMembersCard: View {
    let members: [ClubMemberRecord]
    let today: String
    let onTap: (ClubMemberRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("In the group")
            VStack(spacing: 0) {
                ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    Button {
                        onTap(member)
                    } label: {
                        HStack(spacing: Space.s3) {
                            FriendFace(id: member.athleteID, name: member.displayName, me: member.me)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                                    .font(member.me ? .topsetHeadline : .topsetBody)
                                    .foregroundStyle(Palette.ink).maxLines(1)
                                Text(verbatim: ClubText.member(member, today: today))
                                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                            }
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s2)
                        .frame(minHeight: 60)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }
}

/// Everyone invited and not yet in: who invited them and when, and Waiting or
/// Not now (faded).
struct ClubInvitedCard: View {
    let members: [ClubMemberRecord]
    let today: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Invited")
            VStack(spacing: 0) {
                ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    HStack(spacing: Space.s3) {
                        FriendFace(id: member.athleteID, name: member.displayName, me: member.me)
                        SideBySide {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                                    .font(.topsetBody).foregroundStyle(Palette.ink).maxLines(1)
                                Text(verbatim: ClubText.invited(member, today: today))
                                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        } trailing: {
                            Text(verbatim: ClubText.answer(member)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 60)
                    .opacity(member.state == .declined ? 0.55 : 1)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }
}
