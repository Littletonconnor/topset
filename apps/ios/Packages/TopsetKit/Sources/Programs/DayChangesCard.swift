import DesignSystem
import Foundation
import SwiftUI

/// "This week only" on a program day: each change to this week's session,
/// who made it and why, with Undo beside it. An AI's change shows its mark
/// and the reason it gave; the lifter's own shows a calendar.
struct DayChangesCard: View {
    struct Line: Identifiable, Equatable {
        /// The override's id.
        let id: String
        /// "Claude" for an accepted AI change; nil for the lifter's own.
        let author: String?
        /// "Rest day", "Back Squat → Front Squat".
        let summary: String
        let reason: String?
    }

    let changes: [Line]
    let onUndo: (Line) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("This week only").font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(changes.enumerated()), id: \.element.id) { index, line in
                    if index > 0 { Divider().padding(.leading, Space.s4 + 32 + Space.s3) }
                    row(line)
                }
            }
            .cardSurface()
        }
    }

    private func row(_ line: Line) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            if let author = line.author {
                AIMark(client: author.lowercased(), size: 32)
            } else {
                Image(systemName: "calendar.badge.clock")
                    .font(.footnote.weight(.semibold))
                    .inFixedShape()
                    .foregroundStyle(Palette.accentText)
                    .frame(width: 32, height: 32)
                    .background(Palette.surface3, in: .circle)
                    .accessibilityHidden(true)
            }
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: line.author.map { "\($0): \(line.summary)" } ?? line.summary)
                        .font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let reason = line.reason, !reason.isEmpty {
                        Text(verbatim: "“\(reason)”").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if line.author == nil {
                        Text("Your change").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } trailing: {
                Button("Undo") { onUndo(line) }
                    .buttonStyle(.pill)
                    .accessibilityLabel(Text(verbatim: "Undo \(line.summary)"))
            }
        }
        .padding(Space.s4)
    }
}
