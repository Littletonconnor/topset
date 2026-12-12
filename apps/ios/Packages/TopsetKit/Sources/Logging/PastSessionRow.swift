import DesignSystem
import SwiftUI

/// "Mon, Dec 7 · RPE 8–9" over "230 × 6 · 6 · 5 · 5", and the session's
/// estimated max on the right.
struct PastSessionRow: View {
    let session: PastSession

    var body: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s1) {
                    Text(session.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    if let effort = session.effort { Text(verbatim: "· \(effort)") }
                }
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text(verbatim: session.sets).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
            }
            Spacer(minLength: Space.s2)
            if let max = session.max {
                Text(verbatim: max).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }
}
