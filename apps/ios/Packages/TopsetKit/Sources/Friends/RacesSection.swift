import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Races on Friends: one row each with where the lifter stands, and Start.
/// With none on, a picture of the trail and what a race is. Challenges started before
/// races sit under them, by name, until they end.
struct RacesSection: View {
    let races: [Race]
    let older: [ChallengeRecord]
    let groups: [ClubRecord]
    let sync: SyncService
    let onStart: () -> Void

    @Environment(\.modelContext) private var context

    var body: some View {
        let today = LocalDate.string(for: .now)
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Races")
                Spacer()
                if !races.isEmpty { Button("Start", action: onStart).font(.topsetBody) }
            }
            if races.isEmpty { startRow }
            if !races.isEmpty || !older.isEmpty || !groups.isEmpty {
                VStack(spacing: 0) {
                    ForEach(races) { race in
                        if race.id != races.first?.id { Divider().padding(.leading, 68) }
                        NavigationLink(value: RaceRoute(raceID: race.id)) { row(race, today: today) }
                            .buttonStyle(.plain)
                    }
                    ForEach(older) { challenge in
                        if !races.isEmpty || challenge.id != older.first?.id { Divider().padding(.leading, Space.s4) }
                        EndingRow(
                            title: ChallengeRowText.title(challenge),
                            detail: ChallengeText.timing(
                                startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
                        ) { leave(challenge) }
                    }
                    ForEach(groups) { group in
                        if !races.isEmpty || !older.isEmpty || group.id != groups.first?.id {
                            Divider().padding(.leading, Space.s4)
                        }
                        EndingRow(title: group.name, detail: String(localized: "Every month")) {
                            Task { _ = await sync.leaveClub(group.id) }
                        }
                    }
                }
                .cardSurface()
            }
        }
    }

    private var startRow: some View {
        Button(action: onStart) {
            VStack(alignment: .leading, spacing: 0) {
                ComingAlong(faceSize: 36).frame(height: 116)
                startWords
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var startWords: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Race a friend").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Fullest bar or furthest on the trail, by Sunday")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
    }

    private func row(_ race: Race, today: String) -> some View {
        HStack(spacing: Space.s3) {
            RaceFace(side: race.friend)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(race.friend.firstName) · \(RaceText.name(race.kind))")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .maxLines(1)
                Text(verbatim: RaceText.detail(race, today: today))
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .maxLines(1)
            }
            Spacer(minLength: Space.s2)
            RaceGlance(race: race)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// Two people's challenge ends for both; a group's goes on without the lifter.
    private func leave(_ challenge: ChallengeRecord) {
        let book = ChallengesBook(context: context)
        if challenge.state == .invited {
            book.decline(challenge.id)
        } else if challenge.kind.isPair {
            book.pause(challenge.id)
        } else {
            book.leave(challenge.id)
        }
        sync.schedule()
    }
}

/// A challenge from before races: its name, when it ends, and a way out.
private struct EndingRow: View {
    let title: String
    let detail: String
    let onLeave: () -> Void

    @State private var asking = false

    var body: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetBody).foregroundStyle(Palette.ink).maxLines(1)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: Space.s2)
            MoreMenu {
                Button("Leave", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { asking = true }
            }
        }
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s2)
        .frame(minHeight: 60)
        .confirmationDialog("Leave \(title)?", isPresented: $asking, titleVisibility: .visible) {
            Button("Leave", role: .destructive, action: onLeave)
        }
    }
}

/// A race's page, pushed from its row.
struct RaceRoute: Hashable {
    let raceID: String
}
