import DesignSystem
import SwiftUI

/// The small uppercase label at the top of each widget, like `SectionLabel`
/// in the app.
struct WidgetLabel: View {
    let text: String
    var accent = false

    var body: some View {
        Text(verbatim: text)
            .font(.topsetMicro)
            .textCase(.uppercase)
            .tracking(0.8)
            .foregroundStyle(accent ? Palette.accentText : Palette.ink2)
            .lineLimit(1)
    }
}
