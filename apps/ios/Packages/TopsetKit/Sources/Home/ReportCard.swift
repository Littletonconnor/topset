import DesignSystem
import Store
import SwiftUI

/// The AI's newest check-in or block review, until the lifter opens it.
/// Reports send no notification of their own; they wait here.
struct ReportCard: View {
    let report: SavedReport
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            Card {
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel(verbatim: "\(report.author) · \(report.kindTitle)", accent: true)
                    Text(verbatim: report.headline)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: report.next)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the report")
    }
}
