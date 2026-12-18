import DesignSystem
import SwiftUI

/// One pinned item under Edit Pinned: its symbol and name.
struct PinnedRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon(systemImage)
            Text(verbatim: title).font(.topsetBody).foregroundStyle(Palette.ink).lineLimit(2)
        }
    }
}
