import Contracts
import DesignSystem
import Store
import SwiftUI

/// A friend's invite: what it is and until when in its picture, who asked, how
/// it goes in three steps, and one answer. A sheet from its row on Today and on Friends.
struct RaceInviteCard: View {
    let race: Race
    /// Says yes, and answers how that went.
    let join: () async -> SyncService.ChallengeAnswer
    /// Says no; the friend is not told.
    let onDecline: () -> Void
    /// The yes went through and the card has said so.
    let onJoined: () -> Void

    /// How far the lifter's yes has got.
    private enum Yes { case unsaid, sending, sent }
    @State private var yes = Yes.unsaid
    @State private var refusal: String?

    /// Long enough to read "You’re in" before the page closes.
    private static let beat: Duration = .milliseconds(900)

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
            if !race.more.isEmpty { Card { RaceAnswers(race: race) } }
            if let refusal {
                Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
            }
            ButtonPair {
                CardButton("Not now", .gray) { if yes == .unsaid { onDecline() } }
                CardButton(label, action: sayYes)
            }
            .disabled(yes == .sending)
        }
        .cue(trigger: yes) { _, now in now == .sent ? .success : nil }
    }

    private var label: LocalizedStringKey {
        switch yes {
        case .unsaid: "I’m in"
        case .sending: "Joining"
        case .sent: "You’re in"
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
        .onSky(light)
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

    /// A yes is over when the server has it, whether or not the challenge still waits for someone else.
    private func sayYes() {
        guard yes == .unsaid else { return }
        yes = .sending
        Task {
            refusal = RaceText.refusal(await join())
            guard refusal == nil else {
                yes = .unsaid
                return
            }
            yes = .sent
            try? await Task.sleep(for: Self.beat)
            onJoined()
        }
    }
}
