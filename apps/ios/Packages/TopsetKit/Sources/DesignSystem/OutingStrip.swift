import SwiftUI

/// One run or walk as a stretch of the land, as long as its distance, with
/// the runner or walker at the end of it and the light of the hour they went
/// out. It says nothing to VoiceOver: the distance beside it does.
public struct OutingStrip: View {
    private let share: Double
    private let isWalk: Bool
    private let light: TrailLight

    private static let height: CGFloat = 48

    /// - Parameter share: its distance over the longest one's, from 0 to 1.
    public init(share: Double, isWalk: Bool, light: TrailLight) {
        self.share = share
        self.isWalk = isWalk
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = Self.width(share: share, room: proxy.size.width)
            let lifter = 1 - Self.height / 2 / width
            // The shortest strip has no sky to spare for a sun.
            LiftScene(
                isWalk ? "walk" : "run", light: light, across: lifter, sunAcross: width > 110 ? lifter - 0.38 : -1
            )
            .frame(width: width)
            .clipShape(.rect(cornerRadius: Radius.md))
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
    }

    /// Never narrower than the lifter in it.
    static func width(share: Double, room: CGFloat) -> CGFloat {
        max(min(height, room), room * min(max(share, 0), 1))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s3) {
        OutingStrip(share: 1, isWalk: false, light: .day)
        OutingStrip(share: 0.6, isWalk: true, light: .dusk)
        OutingStrip(share: 0.05, isWalk: true, light: .night)
    }
    .padding()
    .background(Palette.surface1)
}
