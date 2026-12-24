import DesignSystem
import SwiftUI
import WidgetKit

/// A Home Screen widget about a loaded bar: the bar in the landscape, lit for
/// the hour, with the words over the sky, as the lifter stands in
/// `SceneWidget`. Where iOS takes the background away the bar stays.
struct BarSceneWidget<Bar: View, Words: View>: View {
    let date: Date
    /// The bar, starting this far from the leading edge.
    @ViewBuilder let bar: (_ leading: CGFloat) -> Bar
    /// The words, in the ink they need for what is behind them.
    @ViewBuilder let words: (_ ink: Color, _ quiet: Color) -> Words

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.widgetContentMargins) private var margins

    var body: some View {
        let light = TrailLight(at: date)
        let plain = mode != .fullColor || !showsBackground
        let small = family == .systemSmall
        StillPicture { bar(small ? 6 : 146) }
            .frame(height: small ? 96 : 150)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            // Past the margins, so the bar runs off the widget's edges.
            .padding(
                EdgeInsets(
                    top: -margins.top, leading: -margins.leading, bottom: -margins.bottom, trailing: -margins.trailing)
            )
            .overlay(alignment: .topLeading) {
                words(plain ? Palette.ink : light.ink, plain ? Palette.ink2 : light.ink)
                    .frame(maxWidth: small ? .infinity : 136, maxHeight: .infinity, alignment: .topLeading)
            }
            .containerBackground(for: .widget) { Landscape(light: light, leading: small ? .hills : .lowHills) }
    }
}
