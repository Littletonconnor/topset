import Contracts
import DesignSystem
import SwiftUI

/// Makes a play and says why it didn't go through, or nil when it did.
typealias MakePlay = (ChallengePlayRecord) async -> String?

/// What is in the panel of a game's page: everyone in it, what moves it on,
/// and the button that is the lifter's to tap now.
struct GamePanel: View {
    let race: Race
    /// Whom the lifter throws the ball to.
    @Binding var catcher: String?
    let play: MakePlay
    let start: RaceStarts
    /// In a card over a picture, so a long list scrolls inside it.
    var inPanel = false

    @Environment(\.liveBarShown) private var liveBarShown
    @State private var playing = false
    @State private var refusal: String?
    @State private var calling = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if race.kind != .ball || !race.hasStarted { RacePagePeople(race: race, inPanel: inPanel) }
            Text(verbatim: refusal ?? GameText.note(race))
                .font(.topsetFootnote)
                .foregroundStyle(refusal == nil ? Palette.ink2 : Palette.attention)
            if let prize = race.playingFor { PlayedFor(prize) }
            if race.hasStarted { buttons }
        }
        .sheet(isPresented: $calling) { MatchCallSheet(race: race, play: play) }
        .cue(.selection, trigger: catcher)
    }

    @ViewBuilder
    private var buttons: some View {
        switch race.kind {
        case .ball:
            if let first = race.catchers.first {
                throwing(to: race.catchers.first { $0.id == catcher } ?? first)
            } else if race.isMyTurn {
                workout
            }
        case .sun: if race.me.share < 1, race.game.sun?.setOn == nil { workout }
        case .relay: if race.isMyTurn { cardio }
        case .match: match
        case .bingo: if race.bingoWantsCardio { cardio } else { workout }
        case .workouts, .lift, .distance, .minutes: EmptyView()
        }
    }

    @ViewBuilder
    private var workout: some View {
        if !liveBarShown { CardButton("Start workout", systemImage: "play.fill", action: start.workout) }
    }

    @ViewBuilder
    private var cardio: some View {
        if !liveBarShown { CardButton("Start cardio", systemImage: "figure.mixed.cardio", action: start.cardio) }
    }

    // MARK: Pass the ball

    @ViewBuilder
    private func throwing(to friend: Race.Side) -> some View {
        if race.catchers.count > 1 {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s4) {
                    ForEach(race.catchers) { side in
                        Button {
                            catcher = side.id
                        } label: {
                            CatcherFace(side: side, isPicked: side.id == friend.id)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: side.firstName))
                        .accessibilityAddTraits(side.id == friend.id ? .isSelected : [])
                    }
                }
                .padding(Space.s1)
            }
            .scrollIndicators(.hidden)
        }
        CardButton(verbatim: String(localized: "Throw it to \(friend.firstName)")) { make(.toss(to: friend.id)) }
            .disabled(playing)
    }

    // MARK: Match me

    @ViewBuilder
    private var match: some View {
        if let match = race.game.match {
            if race.callsNow {
                CardButton("Call a set") { calling = true }
            } else if race.owesAnswer, let move = match.move, let target = race.me.play.target {
                CardButton(verbatim: String(localized: "I did \(GameText.set(target, of: move))")) {
                    make(.match(round: match.round))
                }
                .disabled(playing)
                CardButton("Take the letter", .gray) { make(.letter(round: match.round)) }.disabled(playing)
            }
        }
    }

    private func make(_ move: ChallengePlayRecord) {
        playing = true
        Task {
            refusal = await play(move)
            playing = false
        }
    }
}

/// How a challenge's page starts something that counts for it.
struct RaceStarts {
    /// Starts today's workout.
    let workout: () -> Void
    /// Opens Cardio.
    let cardio: () -> Void
}

/// A friend the ball can go to.
private struct CatcherFace: View {
    let side: Race.Side
    let isPicked: Bool

    var body: some View {
        VStack(spacing: Space.s1) {
            RaceFace(side: side, size: 52)
                .overlay { if isPicked { Circle().strokeBorder(Palette.accent, lineWidth: 3).padding(-Space.s1) } }
                .padding(Space.s1)
            Text(verbatim: side.firstName)
                .font(.topsetFootnote)
                .foregroundStyle(isPicked ? Palette.ink : Palette.ink2)
                .maxLines(1)
        }
        .contentShape(.rect)
    }
}
