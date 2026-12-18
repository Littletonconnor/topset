import DesignSystem
import SwiftUI

/// How a chart's number moved, under the number: "↑ 19 lb since Sep 4" in
/// green, the same in grey without an arrow when it fell, or a plain note.
struct ChartDetailView: View {
    let detail: ChartDetail

    var body: some View {
        switch detail {
        case .change(let text, let up, let since):
            HStack(spacing: Space.s1) {
                if up { Image(systemName: "arrow.up").font(.caption.weight(.bold)) }
                Text(verbatim: text)
                Text(verbatim: since).foregroundStyle(Palette.ink2).fontWeight(.medium)
            }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(up ? Palette.statusUp : Palette.ink2)
        case .note(let text):
            Text(verbatim: text)
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        case .empty:
            EmptyView()
        }
    }
}
