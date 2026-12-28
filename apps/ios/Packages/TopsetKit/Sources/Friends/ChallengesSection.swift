import Contracts
import DesignSystem
import SwiftUI

/// Challenges on Friends: a card for each that is on, with everyone in its picture, Start beside the
/// title and past challenges under them. With none on, what one is and the way to start.
struct ChallengesSection: View {
    let races: [Race]
    /// A challenge has ended or a trophy is won, so past challenges has something in it.
    let hasPast: Bool
    /// "Zia won Walks and runs", the newest of them; nil while there is only a trophy.
    let newest: String?
    /// The closest of the challenges that start themselves; nil with none under way.
    let automatic: Automatic?
    /// How many of those are on: "3 on".
    let automaticOn: String
    /// "2026-12-24".
    let today: String
    let onStart: () -> Void

    var body: some View {
        TitledSection("Challenges") {
            // With none on, the card under it has the button.
            if !races.isEmpty || automatic != nil {
                Button("Start", action: onStart)
                    .accessibilityLabel("Start a challenge")
                    .accessibilityInputLabels(["Start", "Start a challenge"])
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.s3) {
                if races.isEmpty, automatic == nil { start }
                ForEach(races) { RaceCard(race: $0, today: today) }
                if let automatic { AutomaticCard(automatic: automatic, today: today) }
                AutomaticLink(value: automaticOn)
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
                VStack(alignment: .leading, spacing: 2) {
                    Text("Past challenges").font(.topsetBody).foregroundStyle(Palette.ink)
                    if let newest {
                        Text(verbatim: newest).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
                    }
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
