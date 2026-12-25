import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A challenge from before races, until it ends: where it stands, a picture
/// of it, and everyone in it with what they have done or that they haven't
/// answered. One the lifter was asked to can be answered here.
struct OlderChallengeScreen: View {
    let challengeID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var challenge: ChallengeRecord?
    @State private var week = FriendsWeek.empty
    @State private var leaving = false
    @State private var joining = false
    @State private var refusal: String?

    var body: some View {
        ScrollView {
            if let challenge {
                VStack(alignment: .leading, spacing: Space.s4) {
                    title(challenge)
                    OlderChallengePicture(challenge: challenge, colors: week.colors)
                        .frame(height: 180)
                        .cardSurface()
                        .clipShape(.rect(cornerRadius: Radius.xl))
                    Text(verbatim: refusal ?? ChallengeRowText.rule(challenge.kind))
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                    if case .asked = ChallengeRowText.stage(challenge) {
                        ButtonPair {
                            CardButton(joining ? "Joining" : "I’m in", action: join).disabled(joining)
                            CardButton("Not now", .gray, action: leave)
                        }
                    }
                    people(challenge)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu {
                    Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                        leaving = true
                    }
                }
            }
        }
        .confirmationDialog(
            "Leave \(challenge.map(ChallengeRowText.title) ?? "")?", isPresented: $leaving, titleVisibility: .visible
        ) {
            Button("Leave", role: .destructive, action: leave)
        }
        .refreshable { await sync.syncNow() }
        .onChange(of: states.first?.version, initial: true) { read() }
    }

    private func read() {
        guard let state = states.first else { return }
        week = FriendsWeek(tab: state.tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
        challenge = (state.challenges.running + state.challenges.invites).first { $0.id == challengeID }
    }

    private func title(_ challenge: ChallengeRecord) -> some View {
        let today = LocalDate.string(for: .now)
        let time = ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
        return VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: "\(ChallengeRowText.title(challenge)) · \(time)")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            Text(verbatim: ChallengeRowText.heading(challenge, today: today))
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
        }
        .accessibilityElement(children: .combine)
    }

    private func people(_ challenge: ChallengeRecord) -> some View {
        let members = challenge.members.filter(\.me) + challenge.members.filter { !$0.me }
        return VStack(spacing: 0) {
            ForEach(members) { member in
                if member.id != members.first?.id { Divider().padding(.leading, 68) }
                HStack(spacing: Space.s3) {
                    FriendFace(
                        id: member.athleteID, name: member.displayName, me: member.me,
                        color: week.colors[member.athleteID])
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: ChallengeRowText.line(member, kind: challenge.kind))
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
                .frame(minHeight: 60)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    private func join() {
        joining = true
        Task {
            refusal = RaceText.refusal(await sync.acceptChallenge(challengeID))
            joining = false
        }
    }

    /// Two people's challenge ends for both; a group's goes on without the lifter.
    private func leave() {
        guard let challenge else { return }
        let book = ChallengesBook(context: context)
        if case .asked = ChallengeRowText.stage(challenge) {
            book.decline(challenge.id)
        } else if challenge.kind.isPair {
            book.pause(challenge.id)
        } else {
            book.leave(challenge.id)
        }
        sync.schedule()
        dismiss()
    }
}

/// The challenge as a picture: one bar both load, the lift a duel is on, or
/// everyone on the trail as far as they have got.
struct OlderChallengePicture: View {
    let challenge: ChallengeRecord
    let colors: [String: PlateColor]

    var body: some View {
        Group {
            switch challenge.kind {
            case .both, .week:
                LoadedBar(plates: plates, planned: joined.reduce(0) { $0 + ($1.planned ?? 0) }, leading: 24)
            case .duel:
                LiftScene(challenge.exerciseID ?? "back-squat", light: TrailLight(at: .now))
            case .goal, .league, .miles, .milesGoal, .milesRace, .minutes, .ball, .bingo, .sun, .relay, .match:
                TrailStrip(
                    walkers: walkers, me: joined.first(where: \.me)?.id, light: TrailLight(at: .now), faceSize: 36
                ) { walker in
                    if let member = joined.first(where: { $0.id == walker.id }) {
                        FriendFace(
                            id: member.id, name: member.displayName, me: member.me, size: 36, color: colors[member.id])
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var joined: [ChallengeMemberRecord] { challenge.members.filter { $0.state == .joined } }

    private var plates: [LoadedBar.Plate] {
        joined.flatMap { member in
            Array(
                repeating: LoadedBar.Plate(
                    color: colors[member.id] ?? .red, name: FriendsText.firstName(member.displayName)),
                count: min(member.trained ?? 0, member.planned ?? 0))
        }
    }

    /// As far as each has been, or for training days how much of their own plan they have done.
    private var walkers: [TrailWalker] {
        joined.map { member in
            let share = Double(member.trained ?? 0) / Double(max(member.planned ?? 1, 1))
            return TrailWalker(id: member.id, metres: member.totalM ?? member.metres ?? share * 5000)
        }
    }
}
