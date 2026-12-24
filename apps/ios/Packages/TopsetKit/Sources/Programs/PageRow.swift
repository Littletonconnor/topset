import DesignSystem
import SwiftUI

/// A row that opens a page of its own: a symbol, what it is and its first fact, and a chevron.
struct PageRow: View {
    private let title: String
    private let systemImage: String
    private let detail: String
    private let action: () -> Void

    /// Where the words start, for a divider between two rows.
    static let inset: CGFloat = Space.s4 + 30 + Space.s3

    init(
        _ title: String.LocalizationValue, systemImage: String, detail: String, action: @escaping () -> Void
    ) {
        self.title = String(localized: title)
        self.systemImage = systemImage
        self.detail = detail
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            PageRowLabel(title, systemImage: systemImage, detail: detail)
        }
        .buttonStyle(.plain)
    }
}

/// What a `PageRow` shows, for a link that pushes without a closure.
struct PageRowLabel: View {
    private let title: String
    private let systemImage: String
    private let detail: String

    init(_ title: String, systemImage: String, detail: String) {
        self.title = title
        self.systemImage = systemImage
        self.detail = detail
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon(systemImage)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
