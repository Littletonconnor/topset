import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A challenge over the whole screen: who is winning in the sky, everyone in
/// the picture, and one panel with what each has done, what moves the
/// lifter and the button for it. In the largest text the same parts scroll.
struct RacePage: View {
    let race: Race
    /// Whether everyone has set off from the start.
    let ready: Bool
    /// The friend's page of the lift; nil for other kinds, and when they don't show it.
    let theirs: FriendLiftRoute?
    let start: RaceStarts
    /// Makes a play in a game.
    let play: MakePlay
    let count: CountGo

    @Environment(\.liveBarShown) private var liveBarShown
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var covered: CGFloat = 220
    /// Whom the lifter throws the ball to; the first friend who can catch it until they pick.
    @State private var catcher: String?

    var body: some View {
        if race.kind == .bingo, race.hasStarted, !isOver {
            BingoPage(race: race, start: start, play: play)
        } else if typeSize.isAccessibilitySize {
            scrolled
        } else {
            scene
        }
    }

    private var isOver: Bool { race.isOver(on: LocalDate.string(for: .now)) }

    private var scene: some View {
        let light = TrailLight(at: .now)
        return RaceScene(
            kind: race.kind, sides: race.sides, game: race.throwing(to: catcher), ready: ready, light: light,
            covered: covered
        ) {
            RaceTitle(race: race, alignment: .center)
                .onSky(light)
                .padding(.horizontal, Space.s4)
        }
        .picturePanel(covered: $covered) {
            if race.kind.isFeat, race.stage == .on, !isOver {
                FeatPanel(race: race, start: start, count: count, inPanel: true)
            } else {
                Card { panel(scrolls: true) }
            }
        }
    }

    /// Words this large leave no sky for a picture between them.
    private var scrolled: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                RaceTitle(race: race)
                RacePicture(kind: race.kind, sides: race.sides, game: race.throwing(to: catcher), ready: ready)
                    .frame(height: 200)
                    .cardSurface()
                    .clipShape(.rect(cornerRadius: Radius.xl))
                if race.kind.isFeat, race.stage == .on, !isOver {
                    FeatPanel(race: race, start: start, count: count)
                } else {
                    Card { panel(scrolls: false) }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
    }

    /// - Parameter scrolls: whether a long list scrolls inside the panel.
    @ViewBuilder
    private func panel(scrolls: Bool) -> some View {
        if race.stage != .on {
            VStack(alignment: .leading, spacing: Space.s3) {
                RaceAnswers(race: race, inPanel: scrolls)
                if let prize = race.playingFor { PlayedFor(prize) }
            }
        } else if isOver {
            VStack(alignment: .leading, spacing: Space.s3) {
                RacePagePeople(race: race, inPanel: scrolls)
                Text("The winner shows here once the last day is over for everyone.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                if let prize = race.playingFor { PlayedFor(prize) }
            }
        } else if race.kind.isGame {
            GamePanel(race: race, catcher: $catcher, play: play, start: start, inPanel: scrolls)
        } else {
            VStack(alignment: .leading, spacing: Space.s3) {
                RacePagePeople(race: race, inPanel: scrolls)
                Text(verbatim: Self.note(race)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if let prize = race.playingFor { PlayedFor(prize) }
                if let theirs { TheirLiftRow(route: theirs, name: race.friend.firstName) }
                if !liveBarShown { button }
            }
        }
    }

    @ViewBuilder
    private var button: some View {
        switch race.kind {
        case .workouts:
            if race.me.share < 1 {
                CardButton("Start workout", systemImage: "play.fill", action: start.workout)
            }
        case .lift: CardButton("Start workout", systemImage: "play.fill", action: start.workout)
        case .distance: CardButton("Start a walk or run", systemImage: "figure.walk", action: start.cardio)
        case .minutes: CardButton("Start cardio", systemImage: "figure.mixed.cardio", action: start.cardio)
        default: EmptyView()
        }
    }

    /// What moves the lifter, in a line: "21 sets to go. Sets past your plan don’t pull."
    static func note(_ race: Race) -> String {
        switch race.kind {
        case .workouts:
            let rule =
                race.hasTeams
                ? String(localized: "Each side pulls with its average, and sets past your plan don’t pull.")
                : String(localized: "Sets past your plan don’t pull.")
            return [RaceText.left(race.me).map { "\($0)." }, rule].compactMap { $0 }.joined(separator: " ")
        case .lift:
            let rule = String(localized: "Your bar goes up a hole for each half percent your est. max gains.")
            // Only someone still at zero can be waiting for a first set that counts.
            return ([rule, RaceText.countingSets] + (race.me.gain == 0 ? [RaceText.newToLift] : []))
                .joined(separator: " ")
        case .distance: return String(localized: "Walks and runs count the same.")
        case .minutes: return String(localized: "Every kind of cardio counts.")
        case .ball, .bingo, .sun, .relay, .match: return GameText.note(race)
        case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles: return FeatText.note(race) ?? ""
        }
    }
}

/// "Riley’s Bench Press", opening the lift as the friend trains it.
private struct TheirLiftRow: View {
    let route: FriendLiftRoute
    let name: String

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(route.exerciseID, size: 32)
                Text("\(name)’s \(Catalog.name(route.exerciseID))")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
                Chevron()
            }
            .frame(minHeight: HitTarget.button)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// "Tug of war with Riley · 3 days left", then who is winning.
struct RaceTitle: View {
    let race: Race
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        let today = LocalDate.string(for: .now)
        VStack(alignment: alignment, spacing: Space.s1) {
            DottedText(verbatim: RaceText.detail(race, today: today)).font(.topsetFootnote)
            Text(verbatim: RaceText.title(race, today: today)).font(.topsetTitle1)
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
