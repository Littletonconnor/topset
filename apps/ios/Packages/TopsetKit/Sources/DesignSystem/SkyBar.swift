import SwiftUI

/// One bar standing on the ground of a sky: a week's miles, or one mile of a
/// run. The one that matters is dark by day and bright after dark; the rest are the hills'
/// own colour, lit down the side the light comes from. It comes up out of the
/// ground as the page opens. With nothing in it, it is a low stub. It fills its frame's
/// width, stands on its bottom edge, and says nothing to VoiceOver.
public struct SkyBar: View {
    private let height: CGFloat
    private let isMarked: Bool
    private let light: TrailLight
    private let turn: (place: Int, count: Int)

    /// How tall a bar with nothing in it is.
    private static let stub: CGFloat = 4
    private static let corner: CGFloat = 5.5

    /// - Parameters:
    ///   - height: 0 for a day or a week with nothing in it.
    ///   - isMarked: the one the big number is about.
    ///   - turn: its place in the row and how many are in it, so they come up one after another.
    public init(height: CGFloat, isMarked: Bool, light: TrailLight, turn: (place: Int, count: Int) = (0, 1)) {
        self.height = height
        self.isMarked = isMarked
        self.light = light
        self.turn = turn
    }

    public var body: some View {
        let inks = SkyBarInks(light)
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: Self.corner, bottomLeadingRadius: Self.stub / 2, bottomTrailingRadius: Self.stub / 2,
            topTrailingRadius: Self.corner, style: .continuous)
        Group {
            if height > 0 {
                Arriving { progress in
                    let grown = CGFloat(Turns.share(turn.place, of: turn.count, at: progress))
                    shape
                        .fill(
                            LinearGradient(
                                colors: isMarked ? inks.marked : inks.rest, startPoint: .top, endPoint: .bottom)
                        )
                        .strokeBorder(isMarked ? inks.edge : .clear, lineWidth: 1)
                        .overlay {
                            shape.fill(
                                LinearGradient(
                                    stops: [
                                        .init(color: .white.opacity(0.34), location: 0),
                                        .init(color: .white.opacity(0), location: 0.3),
                                    ], startPoint: .leading, endPoint: .trailing))
                        }
                        .frame(height: Self.stub + (max(height, Self.stub * 2) - Self.stub) * grown)
                }
            } else {
                Capsule().fill(light.ink.opacity(0.35)).frame(height: Self.stub)
            }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

/// A bar's colours at each hour, from its top down. White words stand on the evening
/// skies, so there the bar that matters is the bright one.
struct SkyBarInks {
    let rest: [Color]
    let marked: [Color]
    /// The plate's light along the marked bar.
    let edge: Color

    init(_ light: TrailLight) {
        switch light {
        case .day:
            rest = [0x8FC0CB, 0x5F9DAC].map { TrailLight.color($0) }
            marked = [0x2A5568, 0x0F2B38].map { TrailLight.color($0) }
            edge = TrailLight.color(0xFFF9E3)
        case .dusk:
            rest = [0xC79CCB, 0x9A6FAE].map { TrailLight.color($0) }
            marked = [0xFFF3DC, 0xF7CBA6].map { TrailLight.color($0) }
            edge = .white
        case .night:
            rest = [0x7C9AD6, 0x4C6DAA].map { TrailLight.color($0) }
            marked = [0xF5F8FF, 0xBFD0F4].map { TrailLight.color($0) }
            edge = .white
        }
    }
}

#Preview {
    HStack(spacing: 0) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            HStack(alignment: .bottom, spacing: Space.s3) {
                SkyBar(height: 90, isMarked: false, light: light)
                SkyBar(height: 0, isMarked: false, light: light)
                SkyBar(height: 60, isMarked: true, light: light)
            }
            .padding(Space.s4)
            .background(LinearGradient(colors: light.wordSky, startPoint: .top, endPoint: .bottom))
        }
    }
    .frame(height: 160)
}
