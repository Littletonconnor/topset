import DesignSystem
import SwiftUI

/// Days of cardio in one card, each opening its page, with a last row that
/// leads to the rest.
struct CardioRows: View {
    let days: [CardioEntry]
    /// "All 14 runs"; nil when these are all of them.
    var more: String?
    var onMore: () -> Void = {}
    let onOpen: (RunDay) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(days) { entry in
                if entry.id != days.first?.id { divider }
                Button {
                    onOpen(entry.day)
                } label: {
                    CardioRow(entry: entry)
                }
                .buttonStyle(.plain)
            }
            if let more {
                divider
                LinkRow(title: more, action: onMore)
            }
        }
        .cardSurface()
    }

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + 44 + Space.s3)
    }
}
