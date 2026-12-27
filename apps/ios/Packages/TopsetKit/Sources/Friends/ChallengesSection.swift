import Contracts
import DesignSystem
import Store
import SwiftUI

/// Challenges on Friends: a card for each that is on, with everyone in its picture, Start beside the
/// title and past challenges under them. With none on, what one is and the way to start. The kinds that came before
/// these sit under them, by name, until they end.
struct ChallengesSection: View {
    let races: [Race]
    let older: [ChallengeRecord]
    let groups: [ClubRecord]
    /// A challenge has ended or a trophy is won, so past challenges has something in it.
    let hasPast: Bool
    /// Each person's colour by athlete id.
    let colors: [String: PlateColor]
    /// "2026-12-24".
    let today: String
    let sync: SyncService
    let onStart: () -> Void

    var body: some View {
        TitledSection("Challenges") {
            // With none on, the card under it has the button.
            if !races.isEmpty {
                Button("Start", action: onStart)
                    .accessibilityLabel("Start a challenge")
                    .accessibilityInputLabels(["Start", "Start a challenge"])
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.s3) {
                if races.isEmpty { start }
                ForEach(races) { RaceCard(race: $0, today: today) }
                if !older.isEmpty || !groups.isEmpty { before }
                if hasPast { past }
            }
        }
    }

    private var past: some View {
        NavigationLink(value: PastRacesRoute()) {
            HStack(spacing: Space.s3) {
                Image(systemName: "trophy")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
                    .inFixedShape()
                    .frame(width: 28)
                    .accessibilityHidden(true)
                Text("Past challenges").font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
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
                Text("Race to 100 push-ups, see who hangs from a bar the longest, or who runs the fastest mile.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink)
                CardButton("New challenge", action: onStart)
            }
            .padding(Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}

extension ChallengesRecord {
    /// Past challenges has a result or a trophy to show.
    var hasPast: Bool { !past.isEmpty || !trophies.isEmpty }
}

/// Past challenges, pushed from the foot of Challenges.
struct PastRacesRoute: Hashable {}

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
