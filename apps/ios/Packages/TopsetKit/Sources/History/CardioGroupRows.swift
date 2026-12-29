import DesignSystem
import SwiftUI

/// Kinds of cardio as rows, each leading to its own page: those not done lately, which
/// have no shelf on the rack, and at the largest text all of them.
struct CardioGroupRows: View {
    let kinds: [CardioPage.Kind]
    let onOpen: (CardioGroup) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(kinds) { row in
                if row.id != kinds.first?.id {
                    Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                }
                Button {
                    onOpen(row.kind)
                } label: {
                    label(row)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }

    private func label(_ row: CardioPage.Kind) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(row.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.kind.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: row.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .monospacedDigit()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
