import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One running club: the month's distance against its goal, everyone in it
/// with what they ran (you first, then by name, never ranked), and the
/// months before. The ⋯ menu invites friends, changes the goal (its maker
/// only) and leaves.
struct ClubScreen: View {
    let clubID: String
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var sheet: Sheet?
    @State private var leaving = false
    @State private var refusal: String?

    enum Sheet: String, Identifiable {
        case invite, goal
        var id: Self { self }
    }

    private var club: ClubRecord? { states.first?.clubs.clubs.first { $0.id == clubID } }

    var body: some View {
        ScrollView {
            if let club {
                VStack(alignment: .leading, spacing: Space.s5) {
                    header(club)
                    ClubMembersCard(members: club.members.filter { $0.state == .joined })
                    if !club.months.isEmpty { months(club.months) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let club { menu(club) }
            }
        }
        .refreshable { await sync.syncNow() }
        .sheet(item: $sheet) { which in
            if let club { sheetView(which, club: club) }
        }
        .confirmationDialog("Leave this club?", isPresented: $leaving, titleVisibility: .visible) {
            Button("Leave", role: .destructive, action: leave)
        } message: {
            Text("What you ran this month still counts toward the goal.")
        }
        .alert(
            "This can't be done right now",
            isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
        ) {
            Button("OK") { refusal = nil }
        } message: {
            Text(verbatim: refusal ?? "")
        }
    }

    @ViewBuilder
    private func sheetView(_ which: Sheet, club: ClubRecord) -> some View {
        switch which {
        case .invite:
            ClubInviteSheet(club: club, friends: states.first?.tab.people.filter { !$0.me } ?? [], sync: sync)
        case .goal:
            ClubGoalSheet(club: club, sync: sync)
        }
    }

    private func menu(_ club: ClubRecord) -> some View {
        MoreMenu {
            Button("Invite friends", systemImage: "person.badge.plus") { sheet = .invite }
            if club.canEditGoal {
                Button("Change goal", systemImage: "flag") { sheet = .goal }
            }
            Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { leaving = true }
        }
    }

    private func header(_ club: ClubRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: club.name)
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
            Text(verbatim: ClubText.month(club))
                .font(.topsetCallout)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
            ClubBar(fill: ClubText.fill(club))
            Text(verbatim: ClubText.toGo(club))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
    }

    private func months(_ months: [ClubMonthRecord]) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Months before")
            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    HStack {
                        Text(verbatim: ClubText.pastMonth(month))
                            .font(.topsetBody)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        if month.reached {
                            Image(systemName: "flag.checkered")
                                .foregroundStyle(Palette.ink2)
                                .accessibilityLabel("Reached")
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: 44)
                }
            }
            .cardSurface()
        }
    }

    private func leave() {
        Task {
            let answer = await sync.leaveClub(clubID)
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}

/// Everyone in a club with what they ran this month. You first, then by name.
struct ClubMembersCard: View {
    let members: [ClubMemberRecord]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                if index > 0 { Divider().padding(.leading, 68) }
                HStack(spacing: Space.s3) {
                    FriendFace(name: member.displayName, me: member.me)
                    Text(verbatim: member.me ? "You" : member.displayName)
                        .font(member.me ? .topsetHeadline : .topsetBody)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Spacer(minLength: Space.s2)
                    Text(verbatim: ChallengeText.distance(member.metres))
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
                .padding(.horizontal, Space.s4)
                .frame(minHeight: 56)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }
}
