import DesignSystem
import SwiftUI

/// One row that leads somewhere, in the list at the end of a lift's page:
/// "Strength level, Intermediate". The rows share one card.
struct LinkRow: View {
    let title: String
    var value: String?
    /// The last row has no line under it.
    var isLast = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: title).foregroundStyle(Palette.ink)
                } trailing: {
                    if let value { Text(verbatim: value).foregroundStyle(Palette.ink2) }
                }
                Chevron()
            }
            .font(.topsetBody)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
            .overlay(alignment: .bottom) {
                if !isLast { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
            }
        }
        .buttonStyle(.plain)
    }
}
