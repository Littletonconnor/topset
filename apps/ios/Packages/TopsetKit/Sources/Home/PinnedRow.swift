import DesignSystem
import SwiftUI

/// One pinned item under Edit Pinned. The Est. max card opens Choose lifts.
struct PinnedRow: View {
    let title: String
    let systemImage: String
    let opens: Bool
    let open: () -> Void

    var body: some View {
        if opens {
            Button(action: open) {
                HStack(spacing: Space.s3) {
                    label
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Choose its lifts"))
        } else {
            label
        }
    }

    private var label: some View {
        HStack(spacing: Space.s3) {
            RowIcon(systemImage)
            Text(verbatim: title).font(.topsetBody).foregroundStyle(Palette.ink).lineLimit(2)
        }
    }
}
