import DesignSystem
import SwiftUI

/// A settings row's content: the icon tile, a title, and an optional quiet
/// line under it. Rows put it in a `NavigationLink`, `Button` or
/// `LabeledContent`.
struct SettingsLabel: View {
    private let title: Text
    private let detail: Text?
    private let symbol: String
    private var tint: Color?

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey? = nil, symbol: String) {
        self.title = Text(title)
        self.detail = detail.map { Text($0) }
        self.symbol = symbol
    }

    init(_ title: LocalizedStringKey, verbatimDetail detail: String, symbol: String, tint: Color? = nil) {
        self.title = Text(title)
        self.detail = Text(verbatim: detail)
        self.symbol = symbol
        self.tint = tint
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon(symbol, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                title.foregroundStyle(Palette.ink)
                if let detail {
                    detail.font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }
}
