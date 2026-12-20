import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Ran with on a run's page: the friends who ran it with the lifter, those
/// still asked, and Add who you ran with. Shows only for a lifter with friends.
struct RanWithCard: View {
    let run: RunSummary

    @Environment(SyncService.self) private var sync: SyncService?
    @Query private var states: [FriendsState]
    @State private var picking = false
    @State private var refusal: String?

    private var state: FriendsState? { states.first }
    private var links: [RanWithLinkRecord] {
        (state?.runsTogether.links ?? []).filter { $0.sessionID == run.workoutID }
    }

    var body: some View {
        if let sync, state?.hasFriends == true {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Ran with").font(.topsetHeadline).foregroundStyle(Palette.ink)
                VStack(spacing: 0) {
                    ForEach(links) { link in
                        row(link, sync: sync)
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    }
                    Button {
                        picking = true
                    } label: {
                        Label("Add who you ran with", systemImage: "person.badge.plus")
                            .font(.topsetBody)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, Space.s4)
                    }
                }
                .cardSurface()
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .sheet(isPresented: $picking) {
                RanWithSheet(
                    run: run, friends: state?.tab.people.filter { !$0.me } ?? [],
                    named: Set(links.map(\.friendID)), sync: sync)
            }
        }
    }

    private func row(_ link: RanWithLinkRecord, sync: SyncService) -> some View {
        HStack {
            Text(verbatim: link.displayName).font(.topsetBody).foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s2)
            Text(link.state == .together ? "Ran together" : "Asked")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 44)
        .contextMenu {
            Button("Remove", systemImage: "minus.circle", role: .destructive) {
                Task { refusal = RanWithSheet.problem(await sync.removeRanWith(link.id)) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
