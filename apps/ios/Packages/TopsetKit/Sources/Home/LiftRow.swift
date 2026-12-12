import DesignSystem
import Store
import SwiftUI
import Training

/// One lift from history: its drawing, the best set and when, and the
/// estimated one-rep max.
struct LiftRow: View {
    let stats: ExerciseStats
    let now: Date

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(stats.exerciseID, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: stats.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if let e1rm = stats.bestE1RMLb {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(verbatim: poundsText(e1rm)).numberStyle(.sm).fontDesign(.rounded).foregroundStyle(Palette.ink)
                    Text("est. max").font(.topsetMicro).foregroundStyle(Palette.ink3)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    /// "Best 315 × 5 · 9 days ago", or just when, before there is a best.
    private var subtitle: String {
        let when = stats.lastPerformedAt.formatted(.relative(presentation: .named, unitsStyle: .wide))
        guard let best = stats.bestSetText else { return when }
        return "Best \(best) · \(when)"
    }
}
