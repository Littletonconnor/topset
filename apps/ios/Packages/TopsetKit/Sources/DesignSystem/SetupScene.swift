import SwiftUI

/// What a `SetupCard` shows under its words: the thing itself, in the sky at
/// this hour. Each stands at the foot of the card, so a card that grows with
/// its words only gains sky. It says nothing to VoiceOver: the words do.
public struct SetupScene: View {
    public enum Kind: Equatable, Sendable {
        /// A deadlift with "Strength" picked.
        case goal
        /// Another app's export on its way into Topset.
        case oldWorkouts
        /// A bench press, and Start or Continue.
        case practice(button: String)
        /// A dumbbell and a loaded bar, in the lifter's unit.
        case gym(metric: Bool)
        /// A curl, and what an AI suggests for it.
        case ai
    }

    private let kind: Kind
    private let light: TrailLight

    public init(_ kind: Kind, light: TrailLight) {
        self.kind = kind
        self.light = light
    }

    /// How tall a card is at the default text size.
    static let height: CGFloat = 252
    /// The part at the foot that words stay out of, with a little of the plate behind their last line.
    static let foot: CGFloat = 160
    /// The most a lifter grows to, so they end under the words.
    private static let tallest: CGFloat = 152

    public var body: some View {
        picture.accessibilityHidden(true)
    }

    @ViewBuilder private var picture: some View {
        switch kind {
        case .goal:
            LiftScene("deadlift", light: light, across: 0.72, share: 0.6, tallest: Self.tallest)
                .overlay(alignment: .bottomLeading) {
                    checked(String(localized: "Strength")).padding(Space.s4)
                }
        case .oldWorkouts:
            land.overlay { ExportHandOff() }
        case .practice(let button):
            LiftScene("barbell-bench-press", light: light, across: 0.68, share: 0.6, tallest: Self.tallest)
                .overlay(alignment: .bottomLeading) {
                    StartPill(title: Text(verbatim: button)).inFixedShape().padding(Space.s4)
                }
        case .gym(let metric):
            land.overlay(alignment: .bottomTrailing) {
                WeightBar(plates: [WeightPlate(metric ? 20 : 45, metric: metric)], leading: 8)
                    .frame(height: 145)
                    .padding(.leading, 96)
                    // The bar runs on past the card's edge.
                    .padding(.trailing, -Space.s6)
                    .padding(.bottom, Space.s2)
            }
            .overlay(alignment: .bottomLeading) {
                GymWeight(.dumbbell, label: metric ? "24" : "50")
                    .frame(width: 150, height: 90)
                    .padding(.leading, Space.s2)
                    .padding(.bottom, Space.s1)
            }
        case .ai:
            LiftScene("barbell-curl", light: light, across: 0.76, share: 0.62, tallest: Self.tallest)
                .overlay(alignment: .bottomLeading) {
                    suggestion.padding(.leading, Space.s4).padding(.bottom, Space.s6)
                }
        }
    }

    /// The land with its plate in the middle, under the words however tall the card is.
    private var land: some View {
        GeometryReader { proxy in
            let radius: CGFloat = 64
            Landscape(
                light: light,
                plate: CGRect(
                    x: proxy.size.width / 2 - radius, y: proxy.size.height - 90 - radius, width: radius * 2,
                    height: radius * 2))
        }
    }

    /// Words with a check beside them, on a slip.
    private func checked(_ words: String) -> some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: words).font(.topsetTitle3).onSky(.day)
            DoneCheck(size: 36)
        }
        .inFixedShape()
        .padding(.leading, Space.s4)
        .padding([.vertical, .trailing], Space.s2)
        .background { slip(Capsule()) }
    }

    private var suggestion: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: 6) {
                AIMark(client: "claude", size: 20)
                Text(verbatim: "Claude").font(.topsetLabel).opacity(0.7)
            }
            Text("Add 2 sets of curls on Friday?").font(.topsetFootnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .onSky(.day)
        .inFixedShape()
        .multilineTextAlignment(.leading)
        .frame(width: 128, alignment: .leading)
        .padding(Space.s3)
        .background { slip(SpeechBubble()) }
    }

    /// White paper in the scene, the same in light and dark mode as the rest of the picture.
    private func slip(_ shape: some Shape) -> some View {
        shape.fill(.white).shadow(color: light.shadow.opacity(0.22), radius: 8, y: 4)
    }
}

/// A rounded slip with its point on the trailing side, toward the lifter.
nonisolated private struct SpeechBubble: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 16)
        let middle = rect.maxY - 30
        path.addLines([
            CGPoint(x: rect.maxX - 1, y: middle - 9), CGPoint(x: rect.maxX + 9, y: middle),
            CGPoint(x: rect.maxX - 1, y: middle + 9),
        ])
        path.closeSubpath()
        return path
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            SetupScene(.oldWorkouts, light: light)
                .frame(width: 290, height: 252)
                .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
