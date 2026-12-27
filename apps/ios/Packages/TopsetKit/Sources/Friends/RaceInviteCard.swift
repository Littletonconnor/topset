import Contracts
import DesignSystem
import Store
import SwiftUI

/// A friend's invite: what it is and until when in its picture, who asked, how
/// it goes in three steps, and one answer. A sheet from its row on Today and on Friends.
struct RaceInviteCard: View {
    let race: Race
    let sync: SyncService
    /// Says no; the friend is not told.
    let onDecline: () -> Void

    @State private var joining = false
    @State private var refusal: String?

    private static let picture: CGFloat = 140

    var body: some View {
        VStack(spacing: Space.s4) {
            hero
            Text(verbatim: RaceText.headline(race))
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    RaceSteps(kind: race.kind, aim: race.game.aim, isGroup: !race.more.isEmpty)
                    if let prize = race.playingFor { PlayedFor(prize) }
                }
            }
            if !race.more.isEmpty { Card { RacePeople(rows: RaceText.answers(race)) } }
            if let refusal {
                Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
            }
            ButtonPair {
                CardButton("Not now", .gray, action: onDecline)
                CardButton(joining ? "Joining" : "I’m in", action: join).disabled(joining)
            }
        }
    }

    private var hero: some View {
        let light = TrailLight(at: .now)
        return VStack(spacing: Space.s1) {
            Text(verbatim: RaceText.name(race)).font(.topsetTitle2)
            Text(verbatim: RaceText.invited(race, today: LocalDate.string(for: .now))).font(.topsetBody)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .trailInk(light)
        .frame(maxWidth: .infinity)
        .padding([.horizontal, .top], Space.s4)
        .padding(.bottom, Self.picture)
        .background {
            RacePicture(
                kind: race.kind, sides: race.sides, game: race.game, place: .underWords(height: Self.picture),
                light: light)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private func join() {
        joining = true
        Task {
            refusal = RaceText.refusal(await sync.acceptChallenge(race.id))
            joining = false
        }
    }
}
