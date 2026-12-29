import SwiftUI

/// One mile of a run as a flag beside the road: its time on the cloth, taller
/// the faster it was, and gold for the fastest. Its pole is at its frame's leading
/// edge, it stands on the bottom, and it goes up as the page opens.
/// It says nothing to VoiceOver.
public struct MileFlag: View {
    private let height: CGFloat
    private let time: String?
    private let isFastest: Bool
    private let light: TrailLight
    private let turn: (place: Int, count: Int)

    private static let pole: CGFloat = 3
    /// The cloth's, with a time on it.
    private static let cloth: CGFloat = 24
    /// How far the cloth's end is cut in, as a share of its height.
    private static let notch: CGFloat = 0.3

    /// - Parameters:
    ///   - height: to the top of the pole.
    ///   - time: "9:05"; nil where there is no room for it.
    ///   - turn: its place along the road and how many there are, so they go up one after another.
    public init(
        height: CGFloat, time: String?, isFastest: Bool, light: TrailLight, turn: (place: Int, count: Int) = (0, 1)
    ) {
        self.height = height
        self.time = time
        self.isFastest = isFastest
        self.light = light
        self.turn = turn
    }

    public var body: some View {
        Arriving { progress in
            let up = CGFloat(Turns.share(turn.place, of: turn.count, at: progress))
            HStack(alignment: .top, spacing: 0) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.white, light.steel.face], startPoint: .leading, endPoint: .trailing)
                    )
                    .frame(width: Self.pole)
                flag
                    .padding(.top, 5)
                    // It is raised from the foot of the pole.
                    .offset(y: (1 - up) * max(0, height - Self.cloth))
            }
            .frame(height: height, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .accessibilityHidden(true)
    }

    private var flag: some View {
        let color = isFastest ? Palette.recordShape : Palette.accent
        return FlagCloth(notch: Self.notch)
            .fill(
                LinearGradient(
                    colors: [color, color.mix(with: light.shadow, by: 0.12)], startPoint: .leading, endPoint: .trailing)
            )
            .overlay {
                if let time {
                    Text(verbatim: time)
                        .font(.topsetFootnote.weight(.bold)).monospacedDigit()
                        .foregroundStyle(isFastest ? Palette.onRecord : Palette.onAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .inFixedShape()
                        .padding(.leading, 3)
                        .padding(.trailing, Self.cloth * Self.notch - 1)
                }
            }
            .frame(height: time == nil ? Self.cloth * 0.6 : Self.cloth)
            // Its gold and blue are the picture's own, whatever the phone's setting.
            .environment(\.colorScheme, .light)
    }
}

/// A flag's cloth with a notch cut into its far end.
nonisolated struct FlagCloth: Shape {
    let notch: CGFloat

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - min(rect.height * notch, rect.width / 2), y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

#Preview {
    HStack(spacing: Space.s1) {
        MileFlag(height: 70, time: "9:28", isFastest: false, light: .day)
        MileFlag(height: 130, time: "9:05", isFastest: true, light: .day)
        MileFlag(height: 100, time: nil, isFastest: false, light: .day)
    }
    .frame(width: 140, height: 140)
    .padding()
    .background(LinearGradient(colors: TrailLight.day.wordSky, startPoint: .top, endPoint: .bottom))
}
