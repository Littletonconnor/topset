import DesignSystem
import SwiftUI

/// A workouts challenge over the whole screen: the two of you on one
/// mountain, each as far up as your own finished sets, and one panel with
/// both counts, what is left and Start.
struct ClimbPage: View {
    let race: Race
    /// Whether the faces have set off from the foot.
    let ready: Bool
    /// Starts today's workout.
    let onStart: () -> Void

    @State private var panelHeight: CGFloat = 220

    var body: some View {
        let light = TrailLight(at: .now)
        ClimbScene(sides: race.sides.map { $0.arriving(ready) }, light: light, covered: panelHeight) {
            RaceTitle(race: race, alignment: .center)
                .trailInk(light)
                .padding(.horizontal, Space.s4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .bottom) {
            panel
                .padding(.horizontal, Space.s3)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    panelHeight = $0 + Space.s6
                }
        }
    }

    private var panel: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                RaceFigures(kind: .workouts, sides: race.sides)
                Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if race.me.share < 1 {
                    CardButton("Start workout", systemImage: "play.fill", action: onStart)
                }
            }
        }
    }

    /// What is left, and how it is won.
    private var note: String {
        let rule = String(localized: "The top is your own full plan. Highest on Sunday wins.")
        return [RaceText.left(race.me).map { "\($0)." }, rule].compactMap { $0 }.joined(separator: " ")
    }
}

/// The mountain over a whole screen with two people on it, and its words at
/// the top, however tall they are, with the summit under them.
struct ClimbScene<Words: View>: View {
    let sides: [Race.Side]
    let light: TrailLight
    /// How much of the bottom a panel covers.
    let covered: CGFloat
    @ViewBuilder let words: () -> Words

    /// Where the sky starts and the words end, on the screen.
    @State private var top: CGFloat = 0
    @State private var bottom: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            mountain
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).minY
                } action: {
                    top = $0
                }
                .clearStatusBar(on: light)
                .ignoresSafeArea()
            words()
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).maxY
                } action: {
                    bottom = $0
                }
        }
    }

    private var mountain: some View {
        MountainClimb(
            climbers: sides.map { Climber(id: $0.id, share: $0.share) }, me: sides.first(where: \.me)?.id,
            light: light, place: .screen(covered: covered, words: max(0, bottom - top)), faceSize: 52
        ) { climber, size in
            if let side = sides.first(where: { $0.id == climber.id }) { RaceFace(side: side, size: size) }
        }
    }
}
