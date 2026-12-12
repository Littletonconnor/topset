import DesignSystem
import SwiftUI

/// One row that opens something: an icon tile, a title and a detail line.
struct LogLinkRow: View {
    let symbol: String
    let title: String
    let detail: String
    var chevron = true

    var body: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .frame(width: 36, height: 36)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
            }
            Spacer(minLength: Space.s2)
            if chevron { Chevron() }
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 62)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
