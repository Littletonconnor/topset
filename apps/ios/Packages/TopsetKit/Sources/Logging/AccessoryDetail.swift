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
            .maxLines(1)
    }
}

/// A workout's or cardio's symbol, clock and quiet line: on one line in the bar
/// above the tabs, or as a row of the bubble that opens when both are under way.
struct AccessoryFace: View {
    let symbol: String
    let clock: String
    var isHot = false
    let detail: String
    let style: LiveAccessoryStyle
    let inline: Bool

    var body: some View {
        switch style {
        case .bar:
            HStack(spacing: Space.s3) {
                Image(systemName: symbol).foregroundStyle(Palette.accentText)
                time.font(.system(.headline, weight: .semibold))
                AccessoryDetail(detail, inline: inline)
            }
        case .row:
            HStack(spacing: Space.s4) {
                Image(systemName: symbol).font(.title2).foregroundStyle(Palette.accentText).frame(width: 32)
                    .inFixedShape()
                VStack(alignment: .leading, spacing: 2) {
                    time.font(.system(.title2, weight: .bold))
                    Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .maxLines(1)
                }
            }
        }
    }

    private var time: some View {
        Text(verbatim: clock).monospacedDigit().foregroundStyle(isHot ? Palette.accentText : Palette.ink)
    }
}

/// Where a workout or cardio under way is shown.
public enum LiveAccessoryStyle: Sendable {
    /// Alone, in the bar above the tabs.
    case bar
    /// In the bubble, with the other one.
    case row
}
