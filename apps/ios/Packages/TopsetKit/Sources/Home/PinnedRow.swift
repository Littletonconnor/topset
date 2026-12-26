import DesignSystem
import SwiftUI

/// One pinned item under Edit Pinned: its picture and name.
struct PinnedRow<Mark: View>: View {
    let title: String
    @ViewBuilder let mark: Mark

    var body: some View {
        HStack(spacing: Space.s3) {
            mark
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
        }
    }
}
