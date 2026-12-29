import DesignSystem
import SwiftUI

/// A row that opens a page of its own: what it is and its first fact, and a chevron.
struct PageRow: View {
    private let title: String
    private let detail: String?
    private let action: () -> Void

    /// Where the words of a row with an icon start, for a divider between two of them.
    static let inset: CGFloat = Space.s4 + 30 + Space.s3
    /// Between two rows, from where their words start.
    static var divider: some View { Divider().padding(.leading, Space.s4) }

    init(
        _ title: String.LocalizationValue, detail: String? = nil, action: @escaping () -> Void
    ) {
        self.title = String(localized: title)
        self.detail = detail
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            PageRowLabel(title, detail: detail)
        }
        .buttonStyle(.plain)
    }
}

/// What a `PageRow` shows, for a link that pushes without a closure.
struct PageRowLabel: View {
    private let title: String
    private let detail: String?

    init(_ title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetBody).foregroundStyle(Palette.ink)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
                }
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
