import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A running challenge: what it is, the days left, and everyone's score so
/// far. The ⋯ menu pauses it (illness or injury, no result) or, in a league
/// or a goal, leaves it.
struct ChallengeScreen: View {
    let challengeID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Query private var states: [FriendsState]
    @State private var confirming: Ending?
    @State private var showsRules = false
    @State private var tipClosed = false

    enum Ending: Identifiable {
        case pause, leave
        var id: Self { self }
    }

    private var challenge: ChallengeRecord? {
        let challenges = states.first?.challenges ?? .empty
        return (challenges.running + challenges.invites).first { $0.id == challengeID }
    }

    var body: some View {
        ScrollView {
            if let challenge {
                VStack(alignment: .leading, spacing: Space.s5) {
                    header(challenge)
                    if !tipClosed && (practice != nil || ChallengeGuide.isNew(challenge.kind)) {
                        ChallengeTipCard(kind: challenge.kind) {
                            // The lifter's own first race still shows its steps after the guide.
                            if practice == nil { ChallengeGuide.markSeen(challenge.kind) }
                            tipClosed = true
                        }
                    }
                    if !ChallengeBoard.draws(challenge.kind) || challenge.state == .invited {
                        members(challenge)
                    } else {
                        ChallengeBoard(challenge: challenge, today: LocalDate.string(for: .now))
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .titleOnScroll(challenge.map { ChallengeText.title($0.kind, exerciseID: $0.exerciseID) } ?? "")
        .background(Palette.bg)
        .practiceSpot(.race)
        .practiceSpot(.raceStepsClosed, when: tipClosed)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if let challenge {
                    Button("How it works", systemImage: "info.circle") { showsRules = true }
                    menu(challenge)
                }
            }
        }
        .sheet(isPresented: $showsRules) {
            if let challenge { ChallengeRulesSheet(kind: challenge.kind) }
        }
        .confirmationDialog(
            confirming == .leave ? "Leave this challenge?" : "Pause this challenge?",
            isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
            titleVisibility: .visible, presenting: confirming
        ) { ending in
            Button(ending == .leave ? "Leave" : "Pause", role: .destructive) { end(ending) }
        } message: { ending in
            Text(
                ending == .leave
                    ? ([.milesGoal, .milesRace].contains(challenge?.kind)
                        ? "Your distance so far still counts." : "Your points so far count to Sunday.")
                    : "For illness or injury. It ends for everyone with no result, and you can start a rematch later."
            )
        }
        .refreshable { await sync.syncNow() }
    }

    @ViewBuilder
    private func menu(_ challenge: ChallengeRecord) -> some View {
        if challenge.canPause || !challenge.kind.isPair {
            MoreMenu {
                if challenge.canPause {
                    Button("Pause for illness or injury", systemImage: "pause") { confirming = .pause }
                }
                if !challenge.kind.isPair {
                    Button("Leave", systemImage: "rectangle.portrait.and.arrow.right") { confirming = .leave }
                }
            }
        }
    }

    private func header(_ challenge: ChallengeRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: ChallengeText.title(challenge.kind, exerciseID: challenge.exerciseID))
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
            Text(
                verbatim: ChallengeText.timing(
                    startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: LocalDate.string(for: .now))
            )
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            Text(verbatim: ChallengeText.goalProgress(challenge) ?? ChallengeText.kindDetail(challenge.kind))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
    }

    private func members(_ challenge: ChallengeRecord) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(challenge.members.enumerated()), id: \.element.id) { index, member in
                if index > 0 { Divider().padding(.leading, 68) }
                HStack(spacing: Space.s3) {
                    FriendFace(id: member.athleteID, name: member.displayName, me: member.me)
                    SideBySide {
                        Text(verbatim: member.me ? "You" : member.displayName)
                            .font(member.me ? .topsetHeadline : .topsetBody)
                            .foregroundStyle(Palette.ink)
                            .maxLines(1)
                    } trailing: {
                        Text(verbatim: line(member, kind: challenge.kind))
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
                .frame(minHeight: 56)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    private func line(_ member: ChallengeMemberRecord, kind: ChallengeKind) -> String {
        switch member.state {
        case .invited: "Invited"
        case .left: "Left"
        case .joined: ChallengeText.score(member, kind: kind) ?? "Not started"
        }
    }

    private func end(_ ending: Ending) {
        let book = ChallengesBook(context: context)
        switch ending {
        case .pause: book.pause(challengeID)
        case .leave: book.leave(challengeID)
        }
        sync.schedule()
        dismiss()
    }
}
