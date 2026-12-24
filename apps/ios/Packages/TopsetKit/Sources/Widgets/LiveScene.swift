import DesignSystem
import SwiftUI
import WidgetKit

/// A Live Activity on the Lock Screen: three lines over open sky, the
/// lifter on the land beside them, and one button on the ground. The words keep
/// one ink, because no colour reads on every sky. Nothing sits in a box. The
/// light follows the hour, and Always-On is always night. It is 136 points
/// tall, inside the 160 iOS allows.
struct LiveScene<Words: View, Action: View>: View {
    let exerciseID: String
    @ViewBuilder let words: Words
    @ViewBuilder let action: Action

    @Environment(\.isLuminanceReduced) private var isAlwaysOn

    var body: some View {
        let light = isAlwaysOn ? TrailLight.night : TrailLight(at: .now)
        words
            .foregroundStyle(light.ink)
            // The lifter stands past here.
            .frame(maxWidth: 180, alignment: .leading)
            .padding(.leading, 18)
            .padding(.top, 8)
            // From the top, so the last line ends in the sky.
            .frame(maxWidth: .infinity, minHeight: 136, maxHeight: 136, alignment: .topLeading)
            .overlay(alignment: .bottomTrailing) { action.padding(14) }
            .background {
                LiftScene(exerciseID, light: light, across: 0.67, share: 0.76, leading: .openSky)
                    .overlay { if light != .day { SkyShade(from: .leading) } }
            }
            .environment(\.colorScheme, light == .day ? .light : .dark)
    }
}

/// The land in the expanded Dynamic Island, where only this strip can be
/// coloured: the lifter at its start, then the words and the button.
struct IslandScene<Words: View, Action: View>: View {
    let exerciseID: String
    @ViewBuilder let words: Words
    @ViewBuilder let action: Action

    var body: some View {
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 0) { words }.foregroundStyle(TrailLight.night.ink)
            Spacer(minLength: 0)
            action
        }
        .padding(.leading, 92)
        .padding(.trailing, 14)
        .frame(maxWidth: .infinity, minHeight: 76, maxHeight: 76)
        .background {
            LiftScene(exerciseID, light: .night, across: 0.14)
                .overlay { SkyShade(from: .trailing) }
        }
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
    }
}

/// Darkens the sky behind white words, and leaves the lifter's side clear.
private struct SkyShade: View {
    let from: UnitPoint

    var body: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.5), location: 0), .init(color: .black.opacity(0.42), location: 0.5),
                .init(color: .clear, location: 0.62),
            ],
            startPoint: from, endPoint: from == .leading ? .trailing : .leading)
    }
}
