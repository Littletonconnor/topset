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
        CardioRow(
            day: piece.day, detail: piece.detail,
            value: piece.value.map { [$0, piece.unit].compactMap { $0 }.joined(separator: " ") }
        ) {
            if let bpm = piece.bpm {
                Text("\(Image(systemName: "heart.fill")) \(bpm)")
                    .font(.topsetFootnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.dataHRV)
                    .accessibilityLabel(Text("Average heart rate \(bpm)"))
            }
        }
    }
}
