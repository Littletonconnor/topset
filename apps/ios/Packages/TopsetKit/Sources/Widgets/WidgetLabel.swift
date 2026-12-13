import DesignSystem
import SwiftUI

/// The word or two at the top of each widget: "Today", "This week". Blue on
/// the one widget part that matters, grey otherwise.
struct WidgetLabel: View {
    let text: String
    var accent = false

    var body: some View {
        Text(verbatim: text)
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(accent ? Palette.accentText : Palette.ink2)
            .lineLimit(1)
    }
}
