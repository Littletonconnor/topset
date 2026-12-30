import SwiftUI

/// The way into the practice: the lifter doing two reps of the lift it is
/// about, what it is over the sky, and Start on the ground. The whole card
/// taps. At the largest text sizes the picture goes and the words stand on a card.
public struct PracticeHero: View {
    private let title: LocalizedStringKey
    private let detail: Text
    private let button: LocalizedStringKey
    private let light: TrailLight
    private let action: () -> Void

    private static let lift = "barbell-bench-press"
    private static let height: CGFloat = 248

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ title: LocalizedStringKey, detail: Text, button: LocalizedStringKey, light: TrailLight = .init(at: .now),
        action: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.button = button
        self.light = light
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Group {
                if typeSize.isAccessibilitySize {
                    Card {
                        VStack(alignment: .leading, spacing: Space.s4) {
                            words(title: Palette.ink, detail: Palette.ink2)
                            StartPill(title: Text(button))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    picture
                }
            }
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
    }

    private var picture: some View {
        words(title: light.ink, detail: light.ink)
            .padding(Space.s4)
            // The words end before the plate, and above Start.
            .padding(.bottom, HitTarget.min + Space.s4)
            .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .topLeading)
            .background {
                LiftScene(Self.lift, light: light, across: 0.71, tallest: 150).playing(play)
            }
            .overlay(alignment: .bottomLeading) { StartPill(title: Text(button)).padding(Space.s4) }
            .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var play: LiftPlay? {
        guard !reduceMotion, let motion = LiftMotion.of(Self.lift) else { return nil }
        return LiftPlay(motion: motion, cues: [], replays: 0) { _ in }
    }

    private func words(title ink: Color, detail quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.topsetTitle2).foregroundStyle(ink).accessibilityAddTraits(.isHeader)
            detail.font(.topsetFootnote.weight(.medium)).foregroundStyle(quiet)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            PracticeHero(
                "Practice the basics", detail: Text("Try each one on a made‑up workout"), button: "Start", light: light
            ) {}
        }
    }
    .padding()
    .background(Palette.bg)
}
