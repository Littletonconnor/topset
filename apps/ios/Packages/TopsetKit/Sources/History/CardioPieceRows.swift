import DesignSystem
import Store
import SwiftUI

/// Rides, classes or swims, newest first, in one card: the day and what it
/// was, then its speed and heart rate. Each one opens its own page.
struct CardioPieceRows: View {
    let pieces: [CardioPiece]
    /// "All 15 rides", pushed when there are more than shown.
    var more: String?
    var onMore: () -> Void = {}
    let onOpen: (RunSummary) -> Void

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(pieces) { piece in
                if piece.id != pieces.first?.id { divider }
                Button {
                    onOpen(piece.run)
                } label: {
                    row(piece)
                }
                .buttonStyle(.plain)
            }
            if let more {
                divider
                AllRow(label: more, action: onMore)
            }
        }
        .cardSurface()
    }

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
    }

    private func row(_ piece: CardioPiece) -> some View {
        HStack(spacing: Space.s3) {
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: piece.day).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let detail = piece.detail {
                        Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                Figures(piece: piece)
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// "13.4 mph" over its average heart rate: at the row's end, or under the day at the largest text.
    private struct Figures: View {
        let piece: CardioPiece
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                if let value = piece.value {
                    Text(verbatim: [value, piece.unit].compactMap { $0 }.joined(separator: " "))
                        .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                }
                if let bpm = piece.bpm {
                    Text("\(Image(systemName: "heart.fill")) \(bpm)")
                        .font(.topsetFootnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.dataHRV)
                        .accessibilityLabel(Text("Average heart rate \(bpm)"))
                }
            }
        }
    }
}
