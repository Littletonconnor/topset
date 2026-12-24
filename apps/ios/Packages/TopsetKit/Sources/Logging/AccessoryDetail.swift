import DesignSystem
import SwiftUI

/// The quiet line after the clock in the bar above the tabs. iOS calls the bar
/// inline both beside a shrunken tab bar and, at full width, on a page that
/// hides the tabs; there the line shows only when all of it fits.
struct AccessoryDetail: View {
    private let text: String
    private let inline: Bool

    init(_ text: String, inline: Bool) {
        self.text = text
        self.inline = inline
    }

    var body: some View {
        if inline {
            ViewThatFits(in: .horizontal) {
                line
                Color.clear.frame(width: 0, height: 0)
            }
        } else {
            line
        }
    }

    private var line: some View {
        Text(verbatim: text)
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1)
    }
}
