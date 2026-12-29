import DesignSystem
import SwiftUI

/// What a link into Friends found, in a line and a sentence, with a symbol when it names nobody.
struct InviteMessage: View {
    let symbol: String?
    let title: String
    let detail: String

    init(_ symbol: String?, title: String, detail: String) {
        self.symbol = symbol
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(spacing: Space.s2) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.topsetSymbolEmpty)
                    .foregroundStyle(Palette.ink2)
                    .accessibilityHidden(true)
            }
            Text(verbatim: title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(verbatim: detail)
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
