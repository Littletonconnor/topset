import Contracts
import DesignSystem
import Store
import SwiftUI

/// The challenges that are on: a card each, with everyone in its picture.
/// With none on, what one is and the way to start. The kinds that came before
/// these sit under them, by name, until they end.
struct ChallengesSection: View {
    let races: [Race]
    let older: [ChallengeRecord]
    let groups: [ClubRecord]
    /// Each person's colour by athlete id.
    let colors: [String: PlateColor]
    /// "2026-12-24".
    let today: String
    let sync: SyncService
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if races.isEmpty { start }
            ForEach(races) { RaceCard(race: $0, today: today) }
            if !older.isEmpty || !groups.isEmpty { before }
        }
    }

    private var before: some View {
        VStack(spacing: 0) {
            ForEach(older) { challenge in
                if challenge.id != older.first?.id { Divider().padding(.leading, 68) }
                NavigationLink(value: OlderChallengeRoute(challengeID: challenge.id)) {
                    OlderChallengeRow(challenge: challenge, colors: colors, today: today)
                }
                .buttonStyle(.plain)
            }
            ForEach(groups) { group in
                if !older.isEmpty || group.id != groups.first?.id { Divider().padding(.leading, Space.s4) }
                EndingRow(title: group.name, detail: ChallengeRowText.group(group)) {
                    Task { _ = await sync.leaveClub(group.id) }
                }
            }
        }
        .cardSurface()
    }

    private var start: some View {
        VStack(alignment: .leading, spacing: 0) {
            TrainingTogether().frame(height: 150)
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Challenge your friends").font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "Pull a rope with every set you finish, pass a ball on with each workout, or see who goes furthest."
                    )
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                }
                CardButton("New challenge", action: onStart)
            }
            .padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}

/// A running club from before challenges: its name, how it is going, and a way out.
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
