import DesignSystem
import SwiftUI

/// What the time went into on the page of all cardio: rides, runs, walks and
/// each machine, class or swim, every one leading to its own page.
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
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.kind.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: row.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                if let value = row.value { Text(verbatim: value).font(.topsetHeadline).foregroundStyle(Palette.ink) }
            }
            Chevron()
        }
        .monospacedDigit()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
