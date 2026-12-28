import DesignSystem
import SwiftUI
import WidgetKit

/// A picture drawn once at the size it is shown. The bar is put together from
/// large pictures, more than a widget is allowed to hand over, so the
/// extension hands over one small image of it. It keeps its colours on a
/// tinted Home Screen.
struct StillPicture<Content: View>: View {
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            if let image = image(size: proxy.size) {
                Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor)
            }
        }
        .accessibilityHidden(true)
    }

    private func image(size: CGSize) -> UIImage? {
        guard size.width > 0, size.height > 0 else { return nil }
        let renderer = ImageRenderer(
            content: content.frame(width: size.width, height: size.height).environment(\.colorScheme, scheme)
                .environment(\.isSettled, true))
        renderer.scale = 2
        return renderer.uiImage
    }
}
