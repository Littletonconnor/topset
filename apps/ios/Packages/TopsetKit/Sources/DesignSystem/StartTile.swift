import SwiftUI

/// Something to start in one tap, half a page wide: its name in the sky of a
/// picture that fills the tile, the lifter doing it, and a small play mark on
/// the ground. The words push the picture down as they grow, so they never
/// reach the plate. Two sit side by side.
public struct StartTile: View {
    private let exerciseID: String
    private let title: String
    private let detail: String?
    private let action: () -> Void
    @Environment(\.skyTime) private var skyTime

    private static let height: CGFloat = 172
    /// The lifter and the plate behind them, under the words.
    private static let picture: CGFloat = 112
    private static let figure: CGFloat = 92
    private static let mark: CGFloat = 38

    /// - Parameter detail: the last time, "4 mi, Monday"; nil before the first.
    public init(_ title: String, detail: String?, exerciseID: String, action: @escaping () -> Void) {
        self.exerciseID = exerciseID
        self.title = title
        self.detail = detail
        self.action = action
    }

    public var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(.topsetHeadline)
                // Held open, so the tile keeps its size when the last time is read.
                Text(verbatim: detail ?? " ").font(.topsetFootnote).monospacedDigit()
                Spacer(minLength: Self.picture)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .onSky(light)
            .padding(.horizontal, 14)
            .padding(.top, Space.s3)
            .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: .infinity, alignment: .topLeading)
            .background {
                LiftScene(exerciseID, light: light, across: 0.67, tallest: Self.figure).onTrail()
            }
            .overlay(alignment: .bottomLeading) { play }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// A drawing of a button: the whole tile taps.
    private var play: some View {
        Image(systemName: "play.fill")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.accentText)
            .inFixedShape()
            .frame(width: Self.mark, height: Self.mark)
            .background(.white, in: .circle)
            // White at every hour, so its blue is the one for a light page.
            .environment(\.colorScheme, .light)
            .padding(Space.s3)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: Space.s3) {
        StartTile("Outdoor walk", detail: "1.3 mi today", exerciseID: "walk") {}
        StartTile("Treadmill run", detail: nil, exerciseID: "treadmill-run") {}
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding()
    .background(Palette.bg)
}
