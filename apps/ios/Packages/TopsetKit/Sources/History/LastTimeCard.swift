import DesignSystem
import SwiftUI
import Training

/// The latest session of a lift: each weight on its own line, the top set
/// first and the back-offs under it, each set's RPE below, and what moved
/// since the session before. No row labels: the weights say which is which.
struct LastTimeCard: View {
    let lastTime: LiftPageFigures.LastTime

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                SetLineView(line: lastTime.line, style: .title3, stacked: true)
                if let change = lastTime.change, let before = lastTime.before {
                    HStack(spacing: Space.s1) {
                        ChangeLabel(change: change)
                        Text(verbatim: Self.since(change, before: before))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// "since Dec 7", or "as Dec 7" after Same.
    static func since(_ change: SessionChange, before: Date) -> String {
        let day = before.formatted(.dateTime.month(.abbreviated).day())
        return change == .same ? "as \(day)" : "since \(day)"
    }
}
