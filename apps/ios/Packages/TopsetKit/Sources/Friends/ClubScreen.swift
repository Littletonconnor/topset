import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One running club. It answers who's in, what each ran and when, and who
/// hasn't answered: the month against its goal with what's left per person,
/// everyone in it (you first, then by name, never ranked), who is invited or
/// said Not now and by whom, and the months before. An invite opens here with
/// Accept and Not now on top. The ⋯ menu shows only what the lifter may do.
struct ClubScreen: View {
    let clubID: String
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var sheet: Sheet?
    @State private var confirm: Confirm?
    @State private var refusal: String?

    enum Sheet: Identifiable {
        case invite, goal, rename
        case member(ClubMemberRecord)

        var id: String {
            switch self {
            case .invite: "invite"
            case .goal: "goal"
            case .rename: "rename"
            case .member(let member): "member-\(member.athleteID)"
            }
        }
    }

    enum Confirm { case leave, delete }

    private var club: ClubRecord? { states.first?.clubs.clubs.first { $0.id == clubID } }
    private var clubCount: Int { states.first?.clubs.clubs.filter { $0.state == .joined }.count ?? 0 }
    private var today: String { LocalDate.string(for: .now) }

    var body: some View {
        ScrollView {
            if let club {
                VStack(alignment: .leading, spacing: Space.s5) {
                    if club.state == .invited {
                        ClubInviteCard(club: club, atLimit: clubCount >= ClubText.clubsMax, sync: sync)
                    }
                    ClubHeader(club: club, today: today)
                    ClubMembersCard(
                        members: club.members.filter { $0.state == .joined }, today: today,
                        onTap: { sheet = .member($0) })
                    let asked = club.members.filter { $0.state != .joined }
                    if !asked.isEmpty { ClubInvitedCard(members: asked, today: today) }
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
                if let club, club.state == .joined { menu(club) }
            }
        }
        .refreshable { await sync.syncNow() }
        .sheet(item: $sheet) { which in
            if let club { sheetView(which, club: club) }
        }
        .confirmationDialog(
            confirmTitle, isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }),
            titleVisibility: .visible
        ) {
            if confirm == .delete {
                Button("Delete club", role: .destructive) { act(delete: true) }
            } else {
                Button("Leave", role: .destructive) { act(delete: false) }
            }
        } message: {
            Text(confirm == .delete ? deleteMessage : "Your runs this month still count toward its goal.")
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

    private var confirmTitle: String {
        let name = club?.name ?? ""
        return confirm == .delete ? String(localized: "Delete \(name)?") : String(localized: "Leave \(name)?")
    }

    private var deleteMessage: LocalizedStringKey {
        "It ends for everyone in it and its months go. This can't be undone."
    }

    @ViewBuilder
    private func sheetView(_ which: Sheet, club: ClubRecord) -> some View {
        switch which {
        case .invite:
            ClubInviteSheet(club: club, friends: states.first?.tab.people.filter { !$0.me } ?? [], sync: sync)
        case .goal:
            ClubGoalSheet(club: club, sync: sync)
        case .rename:
            ClubRenameSheet(club: club, sync: sync)
        case .member(let member):
            ClubMemberSheet(member: member, month: club.month, today: today)
        }
    }

    private func menu(_ club: ClubRecord) -> some View {
        MoreMenu {
            Button("Invite friends", systemImage: "person.badge.plus") { sheet = .invite }
            if club.canEditGoal {
                Button("Change goal", systemImage: "flag") { sheet = .goal }
            }
            if club.canRename {
                Button("Rename", systemImage: "pencil") { sheet = .rename }
            }
            Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                confirm = .leave
            }
            if club.canDelete {
                Button("Delete club", systemImage: "trash", role: .destructive) { confirm = .delete }
            }
        }
    }

    private func months(_ months: [ClubMonthRecord]) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Months before")
            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: ClubText.pastMonth(month))
                                .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink)
                            if let part = ClubText.part(month) {
                                Text(verbatim: part).font(.topsetFootnote).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        Spacer(minLength: Space.s2)
                        if month.reached {
                            Image(systemName: "flag.checkered")
                                .foregroundStyle(Palette.ink2)
                                .accessibilityLabel("Reached")
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }

    private func act(delete: Bool) {
        Task {
            let answer: SyncService.StepAnswer
            if delete {
                answer = await sync.deleteClub(clubID)
            } else {
                answer = await sync.leaveClub(clubID)
            }
            refusal = ClubSteps.problem(answer)
            if refusal == nil { dismiss() }
        }
    }
}

/// The club's name, who made it, and the month: distance of goal, the bar,
/// what's left in the days left, last month's result for the first 3 days,
/// and when a quiet club will close.
struct ClubHeader: View {
    let club: ClubRecord
    let today: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: club.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: ClubText.madeBy(club)).font(.topsetCallout).foregroundStyle(Palette.ink2)
            }
            if let last = ClubText.lastMonth(club, today: today) {
                Card {
                    HStack(alignment: .top, spacing: Space.s3) {
                        Image(systemName: last.reached ? "flag.checkered" : "calendar")
                            .font(.topsetSymbolRow).foregroundStyle(Palette.ink2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: ClubText.result(last)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            if let part = ClubText.part(last) {
                                Text(verbatim: part).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: ClubText.month(club)).font(.topsetHeadline).monospacedDigit()
                        .foregroundStyle(Palette.ink)
                    ClubBar(fill: ClubText.fill(club))
                    Text(
                        verbatim: [ClubText.toGo(club), ClubText.pace(club, today: today)].compactMap { $0 }
                            .joined(separator: " · ")
                    )
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                .accessibilityElement(children: .combine)
            }
            if let closing = ClubText.closing(club) {
                Notice(.attention, systemImage: "moon.zzz", title: Text(verbatim: closing))
            }
        }
        .padding(.top, Space.s2)
    }
}
