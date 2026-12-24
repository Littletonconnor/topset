import DesignSystem
import SwiftUI
import WidgetKit

/// A Home Screen widget about one lift: the lifter in the landscape, lit for
/// the hour, with the words over the sky. Where iOS takes the background
/// away (StandBy, or a tinted Home Screen) the lifter stands beside the words.
struct SceneWidget<Words: View>: View {
    let exerciseID: String
    let date: Date
    /// The words, in the ink they need for what is behind them.
    @ViewBuilder let words: (_ ink: Color, _ quiet: Color) -> Words

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    var body: some View {
        let light = TrailLight(at: date)
        let plain = mode != .fullColor || !showsBackground
        words(plain ? Palette.ink : light.ink, plain ? Palette.ink2 : light.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .bottomTrailing) {
                if plain { ExerciseIcon(exerciseID, size: family == .systemSmall ? 64 : 104) }
            }
            .containerBackground(for: .widget) {
                if family == .systemSmall {
                    LiftScene(exerciseID, light: light, across: SmallScene.across, share: SmallScene.share)
                } else {
                    LiftScene(exerciseID, light: light, across: 0.79, share: 0.88, leading: .lowHills)
                }
            }
    }
}
